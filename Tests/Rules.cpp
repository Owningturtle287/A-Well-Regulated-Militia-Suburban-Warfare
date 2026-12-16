#include "MercerRules.h"
#include <cassert>
#include <iostream>
#include <random>
using namespace Mercer;
int main(){
    Match m;
    assert(!m.hit(0,4)); m.begin({}); m.step(2.9); assert(m.elapsed==0); m.step(.2);
    assert(!m.hit(1,0)); assert(!m.hit(-1,2)); assert(m.hit(1,4)); assert(m.hit(0,4,75));
    assert(!m.hit(0,4)); assert(m.people[1].assists==1); assert(m.scores[0]==1);
    assert(m.step(1.99)==0); assert(m.step(.02)==16);
    m.people[0].pending=Kit::decode(15); m.step(44);
    assert(m.field(0,3)); assert(m.hit(4,0,100)); assert(m.step(2)==1);
    assert(m.people[0].equipped.bits()==15); assert(!m.field(0,1));
    assert(m.tactical(0)); assert(!m.tactical(0)); m.step(45); assert(m.field(0,1)); assert(m.tactical(0));
    for(int bits=0;bits<16;++bits) assert(Kit::decode(bits).bits()==bits);
    assert(Kit::decode(16).bits()==0);
    m.begin({}); m.skip(); m.step(360); assert(m.winner()==-1 && m.phase==Phase::Results);
    m.begin({}); m.skip(); for(int i=0;i<40;i++){ assert(m.hit(0,4,100)); m.step(2.5); }
    assert(m.phase==Phase::Results && !m.hit(1,5,100) && m.winner()==0 && m.scores[0]==40);
    for(int hz:{30,60,120}) {
        m.begin({}); m.skip(); auto& p=m.people[0]; assert(p.fire(0)); assert(!p.fire(.01));
        p.reload(0); assert(!p.fire(.5)); assert(m.hit(4,0));
        for(int i=0;i<6*hz;++i){m.step(1./hz); p.motion(1./hz,m.elapsed,false,true);}
        assert(p.aim==1 && p.hp>=99.999 && p.ammo==Full && p.stock==4*Full-1);
    }
    assert(initialQuality(-1)==0 && initialQuality(4096)==1 && initialQuality(8192)==2);
    DisplayTimer timer; timer.start(10); assert(!timer.expired(24.99)); assert(timer.expired(25));
    timer.close(); assert(!timer.expired(45));
    std::mt19937 rng(287);
    for(int round=0;round<100;++round){
        m.begin(Kit::decode(round%16)); m.skip();
        while(m.phase==Phase::Live) {
            m.step(.1); int i=rng()%8, j=rng()%8;
            m.hit(i,j,25.); m.tactical(i); m.field(j,255);
        }
        int kills=0,deaths=0;
        for(auto& p:m.people){kills+=p.eliminations; deaths+=p.deaths;}
        assert(kills==deaths && kills==m.scores[0]+m.scores[1]);
        assert(m.scores[0]<=40 && m.scores[1]<=40);
    }
    std::cout<<"Rules, cooldowns, input timing, display policy and 100 randomized scoring trials passed.\n";
}
