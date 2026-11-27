(() => {
  const KEY='scn-passkey-demo-v12';
  const SESSION='scn-demo-session-v12';
  const enc=new TextEncoder();
  const b64url=b=>btoa(String.fromCharCode(...new Uint8Array(b))).replace(/\+/g,'-').replace(/\//g,'_').replace(/=+$/,'');
  const from64=s=>Uint8Array.from(atob(s.replace(/-/g,'+').replace(/_/g,'/')+'==='.slice((s.length+3)%4)),c=>c.charCodeAt(0));
  const random=n=>crypto.getRandomValues(new Uint8Array(n));
  const email=()=>document.querySelector('#loginEmail').value.trim().toLowerCase();
  const msg=(text,type='info')=>{const el=document.querySelector('#authMessage');el.className='auth-message '+type;el.textContent=text;};
  const validEmail=e=>/^[^\s@]+@scndistribucion\.com\.ar$/i.test(e);
  function enter(){sessionStorage.setItem(SESSION,'1');document.body.classList.remove('auth-locked');document.querySelector('#authGate').classList.add('hidden');}
  async function supported(){return !!(window.PublicKeyCredential&&navigator.credentials&&PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable&&await PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable());}
  async function enroll(){
    const e=email(); if(!validEmail(e)) return msg('Ingresá un correo corporativo @scndistribucion.com.ar.','error');
    if(!await supported()) return msg('Este dispositivo o navegador no informa un autenticador biométrico/Passkey disponible.','error');
    try{
      msg('El dispositivo solicitará huella, rostro, PIN o patrón.','info');
      const credential=await navigator.credentials.create({publicKey:{challenge:random(32),rp:{name:'SCN COBRANZAS'},user:{id:enc.encode(e),name:e,displayName:e},pubKeyCredParams:[{type:'public-key',alg:-7},{type:'public-key',alg:-257}],authenticatorSelection:{authenticatorAttachment:'platform',residentKey:'preferred',userVerification:'required'},timeout:60000,attestation:'none'}});
      localStorage.setItem(KEY,JSON.stringify({email:e,credentialId:b64url(credential.rawId),createdAt:new Date().toISOString()}));
      msg('Acceso del dispositivo registrado. En producción la credencial será validada por Supabase/Edge Function.','success');
      document.querySelector('#bioLoginBtn').disabled=false;
    }catch(err){msg(err.name==='NotAllowedError'?'Registro cancelado o no autorizado.':'No se pudo registrar el acceso del dispositivo.','error');}
  }
  async function loginBio(){
    const saved=JSON.parse(localStorage.getItem(KEY)||'null'); if(!saved)return msg('Primero activá el acceso biométrico en este dispositivo.','error');
    try{
      msg('Validando con el dispositivo…','info');
      await navigator.credentials.get({publicKey:{challenge:random(32),allowCredentials:[{type:'public-key',id:from64(saved.credentialId),transports:['internal']}],userVerification:'required',timeout:60000}});
      msg('Identidad verificada por el dispositivo.','success'); setTimeout(enter,350);
    }catch(err){msg(err.name==='NotAllowedError'?'Ingreso cancelado o no autorizado.':'No se pudo validar la credencial del dispositivo.','error');}
  }
  function conventional(){const e=email();if(!validEmail(e))return msg('Ingresá un correo corporativo @scndistribucion.com.ar.','error');msg('Ingreso de demostración correcto.','success');setTimeout(enter,250);}
  function revoke(){localStorage.removeItem(KEY);document.querySelector('#bioLoginBtn').disabled=true;msg('Credencial local eliminada de esta demostración.','success');}
  window.addEventListener('DOMContentLoaded',async()=>{
    const gate=document.querySelector('#authGate');
    if(sessionStorage.getItem(SESSION)==='1'){gate.classList.add('hidden');document.body.classList.remove('auth-locked');return;}
    const saved=JSON.parse(localStorage.getItem(KEY)||'null');if(saved){document.querySelector('#loginEmail').value=saved.email;document.querySelector('#bioLoginBtn').disabled=false;}
    document.querySelector('#demoLoginBtn').addEventListener('click',conventional);
    document.querySelector('#enrollBioBtn').addEventListener('click',enroll);
    document.querySelector('#bioLoginBtn').addEventListener('click',loginBio);
    document.querySelector('#revokeBioBtn').addEventListener('click',revoke);
    if(!await supported())msg('El navegador no confirma biometría/Passkeys. Podés ingresar con la opción de demostración.','info');
  });
})();