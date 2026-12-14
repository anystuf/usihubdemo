from playwright.sync_api import sync_playwright, expect
from pathlib import Path
import json, re, urllib.parse, mimetypes
ROOT=Path(__file__).resolve().parents[2]/'public/growth-workspace-v05'
ORIGIN='https://workspace.test'
SB='https://ineadvwryvxhkthddelv.supabase.co'
U=lambda n:f'00000000-0000-4000-8000-{n:012d}'
P,S,C,PROG,A,D,ACT,TASK,G,OBS,USER=map(U,range(1,12))
RESULTS=[]
state={'role':'sga','acts':[{'id':ACT,'occurred_on':'2026-11-20','activity_type':'Growth session','summary':'Existing session','source':'Synthetic'}], 'tasks':[{'id':TASK,'title':'Review evidence','status':'Open','owner_label':'QA'}], 'goals':[{'id':G,'title':'Validate','status':'Open'}], 'rpcs':{},'calls':[],'fail_next':False,'expired':False,'deny_patch':False}

def mock_fetch(args):
    u=urllib.parse.urlparse(args['url']); method=args.get('method','GET'); headers=args.get('headers',{}); post=args.get('body');
    from types import SimpleNamespace
    req=SimpleNamespace(post_data=post,post_data_json=json.loads(post) if post else {},headers={k.lower():v for k,v in headers.items()})
    def send(body,status=200): return {'status':status,'body':body}
    state['calls'].append((method,u.path,req.headers.get('authorization'),req.post_data))
    if u.path=='/auth/v1/token':
        d=req.post_data_json
        if d.get('password')=='wrong':return send({'msg':'Invalid login credentials'},400)
        return send({'access_token':'mock-'+state['role'],'expires_in':3600,'user':{'id':USER,'email':d['email']}})
    if u.path=='/auth/v1/logout': return send({})
    if req.headers.get('authorization')!='Bearer mock-'+state['role'] or state['expired']: return send({'message':'JWT expired'},401)
    role=state['role']; readable=role in ('sga','manager'); write=role=='sga'
    if u.path.endswith('/rpc/save_growth_update'):
        if not write:return send({'message':'denied'},403)
        body=req.post_data_json; rid=body['p_request_id']; payload=body['p_payload']
        if rid in state['rpcs']:
            return send({'activity_id':state['rpcs'][rid],'replayed':True})
        new=U(100+len(state['rpcs']));state['rpcs'][rid]=new
        state['acts'].insert(0,{'id':new,'occurred_on':payload['occurred_on'],'activity_type':'Growth session','summary':payload['summary'],'source':payload['source']})
        if state['fail_next']:
            state['fail_next']=False;return {'networkError':True}
        return send({'activity_id':new,'replayed':False})
    table=u.path.rsplit('/',1)[-1]
    if method in ('PATCH','POST'):
        if not write:return send({'message':'denied'},403)
        d=req.post_data_json
        if method=='PATCH':
            if state['deny_patch']:return send([])
            row=state['tasks'][0] if table=='followups' else state['goals'][0];row.update(d);return send([row])
        if table=='objectives':state['goals'].append(dict(id=U(300),**d));return send([state['goals'][-1]],201)
        return send([dict(id=U(301),**d)],201)
    if not readable:return send([])
    data={
      'access_grants':[{'participation_id':P,'role':role}],
      'participations':[{'id':P,'code':'DEMO-IP-01','startup_id':S,'cohort_id':C,'status':'Active'}],
      'startups':[{'id':S,'code':'ST01','name':'Demo Mộc Lab <img src=x onerror=alert(1)>','industry':'AgriTech','stage':'MVP','description':'Demo only','is_synthetic':True}],
      'cohorts':[{'id':C,'program_id':PROG,'code':'IP06','name':'IP06'}], 'programs':[{'id':PROG,'code':'IP','name':'IP'}],
      'activities':state['acts'] if write else [],'objectives':state['goals'],'key_results':[],
      'indicator_assignments':[{'id':A,'definition_id':D,'target':100,'pinned':True}],
      'indicator_definitions':[{'id':D,'code':'R','name':'Revenue','unit':'VND','active':True}],
      'latest_metric_values':[{'observation_id':OBS,'assignment_id':A,'period_start':'2026-11-01','period_end':'2026-11-30','status':'Recorded','value':0}],
      'notes':[],'followups':state['tasks'] if write else [],'document_links':[],'strategic_updates':[],'lifecycle_events':[],'startup_members':[],'people':[]}
    return send(data.get(table,[]))

def passed(s): RESULTS.append(s); print('PASS',s,flush=True)
def login(page,password='password-test'):
    page.locator('[name=email]').fill('qa@example.invalid');page.locator('[name=password]').fill(password);page.get_by_role('button',name='Sign in',exact=True).click()
def openp(page): page.get_by_role('button',name='Open',exact=True).click();expect(page.locator('#details')).to_be_visible();expect(page.get_by_role('heading',name='Unified Growth Update')).to_be_visible()
with sync_playwright() as pw:
    b=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
    ctx=b.new_context(viewport={'width':1440,'height':980});errors=[]
    def fresh():
        p=ctx.new_page();p.on('pageerror',lambda e:errors.append(str(e)));p.on('dialog',lambda d:d.dismiss());p.expose_function('mockFetch',mock_fetch)
        h=(ROOT/'index.html').read_text();h=re.sub(r'<meta http-equiv="Content-Security-Policy"[^>]*>','',h);h=h.replace('<link rel="stylesheet" href="./styles.css">','<style>'+(ROOT/'styles.css').read_text()+'</style>').replace('<script defer src="./app.js"></script>','')
        p.set_content(h);p.evaluate("""() => { window.fetch=async (url,opts={})=>{const d=await window.mockFetch({url,method:opts.method||'GET',headers:opts.headers||{},body:opts.body});if(d.networkError)throw new TypeError('Network error');return new Response(JSON.stringify(d.body),{status:d.status,headers:{'content-type':'application/json'}})};if(!crypto.randomUUID)Object.defineProperty(crypto,'randomUUID',{value:()=>{const a=new Uint8Array(16);crypto.getRandomValues(a);a[6]=(a[6]&15)|64;a[8]=(a[8]&63)|128;const h=Array.from(a,x=>x.toString(16).padStart(2,'0')).join('');return h.slice(0,8)+'-'+h.slice(8,12)+'-'+h.slice(12,16)+'-'+h.slice(16,20)+'-'+h.slice(20)}});for(const key of ['localStorage','sessionStorage'])Object.defineProperty(window,key,{value:{length:0,setItem(){throw Error('Unexpected storage write')},getItem(){return null},removeItem(){throw Error('Unexpected storage write')}}}); }""");p.add_script_tag(content=(ROOT/'app.js').read_text());return p
    p=fresh();expect(p.locator('#login')).to_be_visible();assert not state['calls'];passed('01 unauthenticated load exposes no data or API calls')
    p.screenshot(path=str(ROOT.parent.parent/'login.png'),full_page=True)
    login(p,'wrong');expect(p.locator('#notice')).to_contain_text('Invalid login');expect(p.locator('#login')).to_be_visible();passed('02 login failure remains locked')
    login(p);expect(p.locator('#directoryRows')).to_contain_text('Demo Mộc Lab');assert p.locator('img').count()==0;passed('03 assigned directory, data escaped against HTML injection')
    openp(p);expect(p.locator('#details')).to_contain_text('Recorded 0');passed('04 SGA authorized controls and numeric zero displayed')
    p.locator('[name=summary]').fill('Atomic update QA');p.locator('#addMetric').click();p.locator('.m-start').fill('2026-12-01');p.locator('.m-end').fill('2026-12-31');p.locator('.m-value').fill('0');p.locator('[name=note]').fill('Need feedback');p.locator('[name=followup_title]').fill('Schedule meeting');p.locator('[name=doc_title]').fill('Evidence');p.locator('[name=doc_url]').fill('https://example.com/evidence');p.screenshot(path=str(ROOT.parent.parent/'workspace.png'),full_page=True)
    p.get_by_role('button',name='Save Growth Update').click();expect(p.locator('#notice')).to_contain_text('committed');expect(p.locator('#details')).to_contain_text('Atomic update QA'); rpc=[x for x in state['calls'] if x[1].endswith('/rpc/save_growth_update')][-1];payload=json.loads(rpc[3]);assert payload['p_payload']['metrics'][0]['value']==0 and payload['p_payload']['notes'][0]['followup_title']=='Schedule meeting';passed('05 atomic RPC request includes linked data and reloads history')
    p.get_by_role('button',name='Growth workspace').click();p.locator('[name=summary]').fill('Uncertain network save');state['fail_next']=True;p.get_by_role('button',name='Save Growth Update').click();expect(p.locator('#notice')).to_contain_text('Retry with the same content');p.get_by_role('button',name='Growth history').click();p.get_by_role('button',name='Growth workspace').click();expect(p.locator('[name=summary]')).to_have_value('Uncertain network save');p.get_by_role('button',name='Save Growth Update').click();expect(p.locator('#notice')).to_contain_text('safe retry');assert len(state['rpcs'])==2;passed('06 retry uses unchanged idempotency key after view change')
    p.get_by_role('button',name='Growth workspace').click();p.locator('#newGoal [name=title]').fill('New objective');p.get_by_role('button',name='Create objective').click();expect(p.locator('#notice')).to_contain_text('persisted');expect(p.locator('#details')).to_contain_text('New objective');passed('07 authorized objective creation and refetch')
    p.locator('[data-edit-task] select').select_option('Done');p.get_by_role('button',name='Update follow-up').click();expect(p.locator('#notice')).to_contain_text('persisted');assert state['tasks'][0]['status']=='Done';passed('08 authorized follow-up update')
    state['deny_patch']=True;p.locator('[data-edit-task] select').select_option('Open');p.get_by_role('button',name='Update follow-up').click();expect(p.locator('#notice')).to_contain_text('No record changed');state['deny_patch']=False;passed('09 zero-row update not treated as success')
    p.close();p=fresh();expect(p.locator('#login')).to_be_visible();assert p.evaluate('localStorage.length')==0 and p.evaluate('sessionStorage.length')==0;login(p);openp(p);expect(p.locator('#details')).to_contain_text('Uncertain network save');passed('10 re-login reads persisted mock API data; no token storage')
    p.get_by_role('button',name='Sign out').click();expect(p.locator('#login')).to_be_visible();assert p.locator('#details').inner_text()=='';passed('11 sign out clears private DOM')
    state['role']='manager';login(p);openp(p);expect(p.locator('#details')).to_contain_text('Read-only manager scope');assert p.locator('#growthForm').count()==0 and p.locator('#newGoal').count()==0;passed('12 manager controls absent')
    p.get_by_role('button',name='Sign out').click();state['role']='unassigned';login(p);expect(p.locator('#notice')).to_contain_text('No participation access');assert p.get_by_role('button',name='Open',exact=True).count()==0;passed('13 no-grant account sees no records')
    p.get_by_role('button',name='Sign out').click();state['role']='sga';login(p);openp(p);state['expired']=True;p.get_by_role('button',name='Refresh data').click();expect(p.locator('#login')).to_be_visible();assert p.locator('#details').inner_text()=='';state['expired']=False;passed('14 expired/401 session cleared')
    p.set_viewport_size({'width':390,'height':844});login(p);openp(p);print('OVERFLOW',p.evaluate('()=>[window.innerWidth,document.documentElement.scrollWidth,...Array.from(document.querySelectorAll("*")).filter(e=>e.getBoundingClientRect().right>window.innerWidth+1&&e.getBoundingClientRect().width>0).slice(0,12).map(e=>[e.tagName,e.className,e.getBoundingClientRect().right,e.getBoundingClientRect().width])]'));assert p.evaluate('document.documentElement.scrollWidth <= window.innerWidth');p.screenshot(path=str(ROOT.parent.parent/'mobile.png'),full_page=True);passed('15 mobile 390px no page overflow')
    assert not errors,errors;passed('16 no JavaScript page errors')
    b.close()
(ROOT.parent.parent/'browser_qa.json').write_text(json.dumps({'mode':'Chromium set_content with mock Auth/REST fetch and storage shim; external navigation blocked, actual PostgreSQL tested separately; CSP and actual CORS not exercised','passed':RESULTS,'count':len(RESULTS),'errors':errors},indent=2))
