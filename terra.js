// The Yandex package loads /sdk.js before this file.
window.terra = {
  sdk:null, player:null, incoming:"", ad:"", paused:false, loaded:false,
  ready(){
    this.loaded=true
    this.sdk?.features.LoadingAPI?.ready()
  },
  save(payload){
    if (!this.player) return
    this.next=JSON.parse(payload)
    if (!this.timer) this.timer=setTimeout(()=>{
      this.timer=null
      this.player.setData({terra:this.next},true).catch(console.warn)
    },4000)
  },
  score(key,seconds){
    if(this.player?.isAuthorized())
      this.sdk.leaderboards.setScore(key,seconds).catch(console.warn)
  },
  show(reward){
    this.ad="waiting"
    let earned=false
    const finish=()=>{this.ad=earned?"earned":"closed"}
    const callbacks={onClose:finish,onError:finish,onRewarded:()=>{earned=true}}
    try {
      if(reward) this.sdk.adv.showRewardedVideo({callbacks})
      else this.sdk.adv.showFullscreenAdv({callbacks})
    } catch {finish()}
  }
}
if(window.YaGames) YaGames.init().then(async sdk=>{
  const t=window.terra
  t.sdk=sdk
  if(t.loaded)t.ready()
  sdk.on("game_api_pause",()=>t.paused=true)
  sdk.on("game_api_resume",()=>t.paused=false)
  const p=await sdk.getPlayer()
  const d=await p.getData(["terra"])
  t.incoming=JSON.stringify(d.terra||{})
  t.player=p
}).catch(console.warn)
document.addEventListener("contextmenu",e=>e.preventDefault())
