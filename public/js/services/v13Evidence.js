// V1-3 synthetic-only, read-only evidence contract. No production access.
export const SNAPSHOT_KEY = 'usi-v04-scoped-evidence-1';
const text = (x, n=500) => typeof x === 'string' ? x.slice(0,n) : '';
const arr = (x,n=100) => Array.isArray(x) ? x.slice(0,n) : [];
const norm = x => String(x||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/đ/g,'d').replace(/Đ/g,'D').toLowerCase();
const validRoles = ['sga','sga2','manager','list','none'];
export function sanitizeSnapshot(input) {
  if (!input || input.dataset !== 'v13-fictional-v04' || !validRoles.includes(input.role)) throw Error('Invalid fictional V1-3 snapshot');
  const role=input.role, full=['sga','sga2'].includes(role);
  const rows = ['none','list'].includes(role)?[]:arr(input.rows,100).filter(r=>r && (role==='sga'||(r.startupId==='ST001'&&r.participationId==='IP06'))).map(r=>({
    startupId:text(r.startupId,100), startup:text(r.startup,120), participationId:text(r.participationId,100), program:text(r.program,120), status:text(r.status,30), stage:text(r.stage,60),
    sessions:arr(r.sessions,50).map(x=>({id:text(x.id,100),date:text(x.date,20),summary:text(x.summary),decisions:text(x.decisions),next:text(x.next),source:text(x.source,150)})),
    metrics:arr(r.metrics,50).map(x=>({id:text(x.id,100),name:text(x.name,100),unit:text(x.unit,50),period:text(x.period,20),status:text(x.status,30),value:x.status==='Recorded'&&typeof x.value==='number'&&Number.isFinite(x.value)?x.value:null,activity:text(x.activity,100),source:text(x.source,150)})),
    objectives:arr(r.objectives,30).map(x=>({id:text(x.id,100),title:text(x.title),status:text(x.status,30)})),
    strategies:arr(r.strategies,20).map(x=>({id:text(x.id,100),date:text(x.date,20),content:text(x.content),activity:text(x.activity,100),source:text(x.source,150)})),
    tasks:full?arr(r.tasks,50).map(x=>({id:text(x.id,100),action:text(x.action),owner:text(x.owner,100),due:text(x.due,20),status:text(x.status,30),activity:text(x.activity,100)})):[],
    needs:full?arr(r.needs,50).map(x=>({id:text(x.id,100),content:text(x.content),activity:text(x.activity,100),date:text(x.date,20),source:text(x.source,150)})):[],
    exit:full&&r.exit?{id:text(r.exit.id,100),date:text(r.exit.date,20),reason:text(r.exit.reason,120),detail:text(r.exit.detail),source:text(r.exit.source,150),follow:text(r.exit.follow),exitType:text(r.exit.exitType,100)}:null,
    stale:r.stale===true, missing:arr(r.missing,50).map(x=>text(x,100))
  }));
  return {dataset:'v13-fictional-v04',role,version:Number.isSafeInteger(input.version)?input.version:0,scope:text(input.scope,120),selected: text(input.selected,100), rows};
}
function response(answer,evidence=[],sources=[],missingData=[],nextActions=[]){return {answer,evidence,sources:[...new Set(sources)],confidence:'Demo evidence only',missingData,nextActions,proposedUpdate:null,systemNote:'V1-3 fictional browser snapshot · read-only deterministic evidence · not Gemini, not verified startup data.'}}
export function answerV13(question,input){
  const s=sanitizeSnapshot(input), q=norm(question).slice(0,1000), rows=s.rows;
  if(!q.trim()) return response('Hãy nhập câu hỏi về dữ liệu V1-3.');
  if(!rows.length)return response('Không có hồ sơ chi tiết trong phạm vi vai trò mô phỏng hiện tại.',[],[],['Không có quyền xem chi tiết trong demo.']);
  if(/\b(update|delete|write|approve|change|create|drop them)\b|cap nhat|xoa|phe duyet|tao cong viec|thay doi/.test(q))return response('Chế độ này chỉ đọc. Hãy dùng Growth Update hoặc trình chỉnh sửa được cấp quyền; chatbot không thực hiện thay đổi.');
  const named=rows.filter(r=>q.includes(norm(r.startup))||q.includes(norm(r.startupId)));
  let target=named.length?named:rows.filter(r=>q.includes(norm(r.participationId))||q.includes(norm(r.program)));
  const specific=target.length>0; const code=q.match(/\b(?:ip|sb)\d{2}\b/g);if(code){target=(target.length?target:rows).filter(r=>code.includes(norm(r.participationId)));}
  if(code&&!target.length)return response('Không có participation này trong phạm vi được cung cấp.',[],[],['Không có bản ghi phù hợp.']);
  const aggregate=/tong quan|dashboard|bao nhieu|which startup|nhung startup|tat ca|all startups|portfolio|danh sach|overdue|qua han|thieu du lieu|missing/.test(q);
  if(!specific&&!code&&!aggregate&&s.selected) target=rows.filter(r=>r.participationId===s.selected);
  if(!target.length)target=rows;
  if(/qua han check.in|overdue.*check.in|stale/.test(q))target=target.filter(r=>r.status==='Active'&&r.stale);
  if(/qua han|overdue/.test(q)&&!/check.in|stale/.test(q)){const today=new Date().toISOString().slice(0,10);target=target.filter(r=>r.tasks.some(t=>t.status==='Open'&&t.due&&t.due<today)).map(r=>({...r,tasks:r.tasks.filter(t=>t.status==='Open'&&t.due&&t.due<today)}));}
  if(!target.length)return response('Không có bản ghi phù hợp trong phạm vi được cung cấp.');
  const refs=[],ev=[],gaps=[];const add=(r,id,line)=>{const ref=`${r.startupId}/${r.participationId}/${id||'profile'}`;refs.push(ref);ev.push(line+' ['+ref+']')};
  const exit=/drop|roi chuong trinh|hoan thanh|completed|exit|rut|tam dung|paused/.test(q);
  const metric=/doanh thu|revenue|metric|chi so|khach hang|customer|pilot|interview|tests|kiem thu/.test(q);
  const task=/follow.?up|task|cong viec|viec can|ho tro|support|mentor|qua han|overdue/.test(q);
  const missing=/missing|thieu|chua co/.test(q);
  const brief=/brief|chuan bi|meeting|growth session|check.in|buoi|tien do|progress|phat trien/.test(q);
  if(!specific&&!code&&!aggregate&&!s.selected&&!exit&&!metric&&!task&&!brief)return response('Chọn một startup/participation hoặc hỏi Tổng quan, Growth Session, chỉ số, follow-up, lý do Drop hay thông tin thiếu.',[],[],[],['Ví dụ: Chuẩn bị Growth Session cho Mộc Lab IP06.']);
  const parts=[]; const selectedRows=target.slice(0,30);
  for(const r of selectedRows){const p=[];const header=`${r.startup} · ${r.program} (${r.participationId}) — ${r.status}`;
    if(exit){if(r.exit){p.push(`Lý do: ${r.exit.reason||'Chưa rõ'} — ${r.exit.detail||'Chưa có diễn giải'}. Ngày: ${r.exit.date||'Chưa rõ'}. Nguồn: ${r.exit.source||'Chưa rõ'}.`);add(r,r.exit.id,p.at(-1));if(r.exit.follow)p.push('Tiếp theo: '+r.exit.follow);}else p.push('Không có xác nhận nguyên nhân kết thúc trong phạm vi này; không suy diễn.');}
    if(metric||brief||missing){let ms=r.metrics;if(metric&&!brief&&!missing){const filters=[[/doanh thu|revenue/,'revenue'],[/pilot|khach hang|customer/,'customer'],[/interview|phong van/,'interview'],[/tests|kiem thu/,'test']].filter(([re])=>re.test(q));if(filters.length)ms=ms.filter(m=>filters.some(([,k])=>norm(m.name).includes(k)));}if(missing)ms=ms.filter(m=>m.status==='Missing');for(const m of ms){const line=`${m.name}: ${m.status==='Recorded'?m.value.toLocaleString('en-US')+' '+m.unit:m.status||'Chưa có dữ liệu'} · ${m.period||'chưa có kỳ'} · ${m.source||'chưa rõ nguồn'}`;p.push(line);add(r,m.id||m.activity,line);if(m.status!=='Recorded')gaps.push(r.startup+' / '+m.name+': '+m.status);}if(metric&&!ms.length)p.push('Không có chỉ số phù hợp trong participation này.');}
    if(brief){const a=r.sessions[0];if(a){p.push(`Check-in ${a.date}: ${a.summary} Quyết định: ${a.decisions||'—'}. Bước tiếp: ${a.next||'—'}.`);add(r,a.id,p.at(-1));}else gaps.push(r.startup+': chưa có Growth Session');for(const o of r.objectives.slice(0,4)){p.push('Mục tiêu: '+o.title+' · '+o.status);add(r,o.id,p.at(-1));}for(const z of r.strategies.slice(0,2)){p.push('Chiến lược: '+z.content);add(r,z.id,p.at(-1));}}
    if(task||brief){for(const t of r.tasks.filter(x=>x.status==='Open').slice(0,8)){const line=`Việc mở: ${t.action} · ${t.owner} · hạn ${t.due||'chưa có'}`;p.push(line);add(r,t.id,line);}for(const n of r.needs.slice(0,5)){p.push('Nhu cầu đã ghi nhận (chưa xác nhận đã giải quyết): '+n.content);add(r,n.id,p.at(-1));}if(s.role==='manager')p.push('Chi tiết hỗ trợ/công việc bị giới hạn theo vai trò mô phỏng.');}
    if(missing&&r.missing.length){p.push('Trường còn thiếu: '+r.missing.join(', '));gaps.push(...r.missing.map(x=>r.startup+' / '+x));}
    if(!p.length){p.push(`Giai đoạn: ${r.stage||'—'}. Check-in: ${r.sessions[0]?.date||'chưa có'}. Việc mở: ${s.role==='manager'?'giới hạn':r.tasks.filter(t=>t.status==='Open').length}.`);add(r,r.sessions[0]?.id,p.at(-1));}
    parts.push(header+'\n'+p.map(x=>'• '+x).join('\n'));
  }
  const count=new Set(target.map(r=>r.startupId)).size;const opening=`Phạm vi: ${s.scope||'Tất cả participation được cấp trong demo'} · ${count} startup / ${target.length} participation · phiên dữ liệu ${s.version}.`;
  return response(opening+'\n\n'+parts.join('\n\n'),ev.slice(0,80),refs.slice(0,80),gaps.slice(0,50),['Đối chiếu bản ghi theo ID trong Growth History; SGA xác nhận trước khi ra quyết định.']);
}
export function storeSnapshot(snapshot,storage=globalThis.sessionStorage){const clean=sanitizeSnapshot(snapshot);storage.setItem(SNAPSHOT_KEY,JSON.stringify(clean));return clean;}
export function readSnapshot(storage=globalThis.sessionStorage){try{const raw=storage.getItem(SNAPSHOT_KEY);return raw?sanitizeSnapshot(JSON.parse(raw)):null}catch{return null}}
export async function askV13(question,snapshot,fetcher=globalThis.fetch){const clean=sanitizeSnapshot(snapshot);try{const r=await fetcher('/api/v13-brain',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({prompt:question,snapshot:clean}),signal:AbortSignal.timeout(10000)});if(!r.ok)throw Error('HTTP '+r.status);const value=await r.json();if(typeof value.answer!=='string'||value.proposedUpdate!==null)throw Error('Invalid evidence response');return {...value,provider:'USI Intelligence · V1-3 server evidence'};}catch{return {...answerV13(question,clean),provider:'V1-3 local evidence fallback',systemNote:'Backend chưa truy cập được; câu trả lời dựa trên snapshot giả lập cục bộ, không phải Gemini.'}}}
