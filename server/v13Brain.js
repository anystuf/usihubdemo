import {answerV13} from '../public/js/services/v13Evidence.js';
// Isolated read-only endpoint. Input is a user-owned fictional snapshot, never trusted as official data.
export async function handleV13Request(req,res){
  const send=(status,value)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store'});res.end(JSON.stringify(value));};
  if(req.method!=='POST'){send(405,{error:'Method not allowed'});return;}
  if(!/^application\/json(?:;|$)/i.test(req.headers['content-type']||'')){send(415,{error:'JSON required'});return;}
  const max=256000;let size=0,chunks=[];
  try{for await(const chunk of req){size+=chunk.length;if(size>max){send(413,{error:'Snapshot too large'});return;}chunks.push(chunk)}
    const {prompt,snapshot}=JSON.parse(Buffer.concat(chunks).toString('utf8'));
    if(typeof prompt!=='string'||!prompt.trim()||prompt.length>1000)throw Error('Invalid prompt');
    send(200,answerV13(prompt,snapshot));
  }catch{if(!res.headersSent)send(400,{error:'Invalid fictional snapshot or prompt'});}
}
