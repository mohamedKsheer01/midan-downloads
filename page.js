'use strict'
const html=document.documentElement
const lang=document.getElementById('lang')
const buttons=[...document.querySelectorAll('.os')]
const os=navigator.userAgentData?.platform||navigator.platform||''
const handheld=/Android|iPhone|iPad|iPod/i.test(navigator.userAgent) || (/Mac/.test(os)&&navigator.maxTouchPoints>1)
const detected=handheld?'win':/Mac/i.test(os)?'mac':/Linux/i.test(os)?'linux':'win'
function choose(id){
 for(const b of buttons){
  const selected=b.dataset.id===id
  b.setAttribute('aria-pressed',String(selected))
  document.getElementById(b.dataset.id).hidden=!selected
 }
}
function render(){
 const params=new URLSearchParams(location.hash.slice(1))
 const en=params.get('lang')==='en'
 html.lang=en?'en':'ar'
 html.dir=en?'ltr':'rtl'
 document.title=en?'Download Midan | Desktop 0.1.1':'تحميل ميدان | Midan Desktop'
 lang.querySelector('span').textContent=en?'العربية':'English'
 lang.setAttribute('lang',en?'ar':'en')
 const tab=params.get('os')
 choose(buttons.some(b=>b.dataset.id===tab)?tab:detected)
}
function change(key,value){
 const params=new URLSearchParams(location.hash.slice(1))
 params.set(key,value)
 location.hash=params.toString()
 render()
}
lang.addEventListener('click',()=>change('lang',html.lang==='ar'?'en':'ar'))
buttons.forEach(b=>b.addEventListener('click',()=>change('os',b.dataset.id)))
window.addEventListener('hashchange',render)
render()
lang.hidden=false
document.querySelector('.platforms').hidden=false
document.querySelector('.mobile').hidden=!handheld
html.classList.add('js')
