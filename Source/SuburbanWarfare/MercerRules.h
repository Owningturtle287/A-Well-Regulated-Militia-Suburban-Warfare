#pragma once
// Portable match rules. Time is in unpaused seconds. Only the game mode steps this clock.
#include <array>
#include <algorithm>
#include <cmath>
#include <cstdint>
namespace Mercer
{
constexpr int Count=8, Goal=40, Full=28;
constexpr double Duration=360, Recharge=45;
inline int Team(int i) { return i/4; }
inline bool Valid(int i) { return i>=0 && i<Count; }
enum class Phase { Lobby, Intro, Live, Results };
struct Kit
{
    bool veil=false, reserve=false, composed=false, pale=false;
    int bits() const { return veil+2*reserve+4*composed+8*pale; }
    static Kit decode(int mask)
    {
        if(mask<0 || mask>15) return {};
        return {bool(mask&1),bool(mask&2),bool(mask&4),bool(mask&8)};
    }
    static Kit select(int slot,int custom) { return decode(slot==1?15:slot==2?custom:0); }
};
struct Member
{
    Kit equipped{}, pending{};
    int eliminations=0, deaths=0, assists=0, streak=0, best=0;
    int ammo=Full, stock=4*Full;
    double hp=100, stamina=6, spawnAt=0, upgradeAt=Recharge;
    double hurtAt=-10, nextFire=0, reloadAt=0, aim=0, pulse=-10, readyAt=0;
    bool tactical=true, running=false;
    std::array<double,Count> contributors{};
    bool alive() const { return hp>0; }
    void spawn(double now)
    {
        equipped=pending;
        hp=100; stamina=6; ammo=Full; stock=4*Full; tactical=true;
        hurtAt=pulse=now-10; nextFire=readyAt=now; reloadAt=aim=0; running=false;
        contributors.fill(-100);
    }
    void reload(double now)
    {
        if(alive() && !reloadAt && stock>0 && ammo<Full) reloadAt=now+(ammo?1.45:1.85);
    }
    bool fire(double now)
    {
        if(!alive() || running || reloadAt || now+1e-7<nextFire || now<readyAt || ammo<=0) return false;
        --ammo; pulse=now; nextFire=now+0.105; return true;
    }
    void motion(double dt,double now,bool fast,bool focused)
    {
        if(!alive()) return;
        bool sprint=fast && !focused && !reloadAt && stamina>0;
        if(running && !sprint) readyAt=now+(equipped.composed?0.18:0.135);
        running=sprint;
        stamina=std::clamp(stamina+(running?-dt:fast?0.0:1.25*dt),0.0,6.0);
        aim=std::clamp(aim+((focused && !reloadAt)?dt:-dt)/.22,0.0,1.0);
    }
    void advance(double now,double dt)
    {
        if(!alive()) return;
        if(reloadAt && now>=reloadAt)
        {
            int count=std::min(stock,Full-ammo); ammo+=count; stock-=count; reloadAt=0;
        }
        hp=std::min(100.,hp+50.*std::clamp(now-hurtAt-4.,0.,dt));
    }
};
struct Match
{
    std::array<Member,Count> people{};
    std::array<int,2> scores{};
    double elapsed=0, intro=0;
    Phase phase=Phase::Lobby;
    void begin(Kit chosen)
    {
        *this=Match{}; phase=Phase::Intro;
        for(int i=0;i<Count;++i) {
            people[i].pending=i==0?chosen:Kit::select(i%2,0); people[i].spawn(0);
        }
    }
    void skip() { if(phase==Phase::Intro) phase=Phase::Live; }
    int winner() const { return scores[0]==scores[1]?-1:(scores[1]>scores[0]?1:0); }
    // A returned bit identifies the controller that must be moved to a new start.
    unsigned step(double dt)
    {
        if(dt<=0) return 0;
        if(phase==Phase::Intro) { intro+=dt; if(intro>=3) skip(); return 0; }
        if(phase!=Phase::Live) return 0;
        elapsed=std::min(elapsed+dt,Duration);
        if(elapsed>=Duration) { phase=Phase::Results; return 0; }
        unsigned mask=0;
        for(int i=0;i<Count;++i) {
            auto& p=people[i]; p.advance(elapsed,dt);
            if(!p.alive() && elapsed>=p.spawnAt) { p.spawn(elapsed); mask|=1u<<i; }
        }
        return mask;
    }
    bool hit(int from,int to,double points=25)
    {
        if(phase!=Phase::Live || !Valid(from) || !Valid(to) || Team(from)==Team(to) || points<=0) return false;
        auto& p=people[to]; auto& a=people[from];
        if(!p.alive() || !a.alive()) return false;
        p.contributors[from]=p.hurtAt=elapsed;
        p.hp=std::max(0.,p.hp-points);
        if(!p.alive()) {
            p.streak=0; p.deaths++; p.spawnAt=elapsed+2; p.reloadAt=0;
            a.eliminations++; ++a.streak; a.best=std::max(a.best,a.streak);
            for(int i=0;i<Count;++i)
                if(i!=from && elapsed-p.contributors[i]<=6) people[i].assists++;
            if(++scores[Team(from)]>=Goal) phase=Phase::Results;
        }
        return true;
    }
    bool tactical(int id)
    {
        if(phase!=Phase::Live || !Valid(id)) return false;
        auto& p=people[id];
        if(!p.alive() || !p.tactical) return false;
        p.tactical=false; return true;
    }
    bool field(int id,unsigned nearby)
    {
        if(phase!=Phase::Live || !Valid(id)) return false;
        auto& p=people[id];
        if(!p.alive() || elapsed<p.upgradeAt) return false;
        if(p.equipped.reserve) {
            if(p.tactical) return false;
            p.tactical=true;
        } else {
            for(int i=0;i<Count;++i)
                if(Team(i)==Team(id) && (i==id || (nearby&(1u<<i))) && people[i].alive()) people[i].stamina=6;
        }
        p.upgradeAt=elapsed+Recharge; return true;
    }
};
inline int initialQuality(long long dedicatedMiB)
{
    // Unknown or shared memory gets a conservative default. Never infer speed from a brand.
    return dedicatedMiB>=8192?2:dedicatedMiB>=4096?1:0;
}
struct DisplayTimer
{
    double deadline=-1;
    void start(double now) { deadline=now+15.; }
    bool active() const { return deadline>=0.; }
    bool expired(double now) const { return active() && now>=deadline; }
    void close() { deadline=-1; }
};
}
