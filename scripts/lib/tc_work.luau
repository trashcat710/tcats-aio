-- Daybook | careers and operator-owned service businesses.
-- Existing shop anchors from map_shops.csv (verified DOM vectors).
-- These are customers and suppliers. No ownership flags on the story shops.
local Work={}
local shops={
    {"Vivi's Vegan Deli",-1322.81,2902.51,10.42},
    {"Xero Belville",-1421.14,2522.92,13.74},
    {"Belville Electronics",-1304.36,2901.78,11.67},
    {"Alpha Gas Station",-797.59,2942.05,7.6},
    {"24/7 Belville",-1794.47,2703.51,17.79},
    {"Robusta Coffee",-937.07,-992.08,1.65},
    {"Zenith Gym",-825.5,-558.02,1.97},
    {"Tech Point",-693.87,-838.45,3.78},
    {"Xero Tequesta",-1104.93,-880,1.72},
    {"Los Bollos",-1164.9,-1185.35,2.13}
}
-- Each franchise operates out of an existing public shop. Match its live
-- interior to the player instead of persisting an engine instance number.
-- The second hire shares the first employee's demand. With both hires
-- and equipment, net after prepaid restocks is twice the solo baseline.
local tracks={
    {job="Courier",company="Lunch Rush",cost=100000,bonus=300,
     desk={"Vivi's Vegan Deli",-1322,2900,11.37},front={-1320.6,2895.1,10.45},
     crew={{"Jo / cook",3500,710,210},{"Luz / driver",5000,550,250}},cap=12000,
     actions={"PACK ORDER","HAND OFF ORDER","HAND OFF ORDER"},
     routes={{"Belville lunch run",70,1,2},{"Tequesta coffee run",85,6,7},{"Catering round",600,1,4,2}}},
    {job="Field technician",company="Signal Works",cost=150000,bonus=450,
     desk={"Belville Electronics",-1311.4,2900,11.36},front={-1311.4,2895.1,10.45},
     crew={{"Kai / repair tech",5000,1100,300},{"Rae / installer",6500,860,380}},cap=18000,
     actions={"SELECT PARTS","SERVICE TERMINAL","SERVICE TERMINAL"},
     routes={{"Belville service",105,3,2,5},{"Tequesta service",120,8,9,10},{"County service",900,3,4,5}}}
}
-- One unit is a service batch for one employee for one trading period.
local supplies={
    {goods="Meal crates",supplier=5,unit=50,carrier=30,gear="Prep line",shelf="Walk-in cooler",fees={12500,25000,15000}},
    {goods="Repair kits",supplier=2,unit=75,carrier=45,gear="Test bench",shelf="Parts racks",fees={18000,40000,22500}}
}
local PERIOD=180
local BATCH,ETA=12,90
local function capacity(r) return r.space==1 and 48 or 24 end
local function ceiling(r) return r.track.cap*(1+r.vault) end
local REQUIRED=3
local function tier(n)
    if n>=8 then return "Senior",20,"Top grade" end
    if n>=3 then return "Regular",10,(8-n).." to Senior" end
    return "Trainee",0,(3-n).." to Regular"
end
local function read(id,index)
    local key="work1_"..id.."_"..index
    local raw=vise.storage.get(key)
    local v={0,0,0,0,0,0,0,0,0,0,0,0}
    local t=tracks[index]
    if raw~=nil and raw~="" then
        if type(raw)~="string" or raw:sub(1,8)=="pending|" then error("Work payment needs review",0) end
        local a=string.split(raw,",")
        if not ((a[1]=="w1" and #a==4) or (a[1]=="w2" and #a==8) or (a[1]=="w3" and #a==13)) then error("Unknown work record",0) end
        for i=2,#a do
            local k=tonumber(a[i])
            if not k or not a[i]:match("^%d+$") or k>2147483647 then error("Bad work amount",0) end
            v[i-1]=k
        end
        if #a<13 and v[3]>0 then v[8]=BATCH end
        if v[10]>1 or v[11]>1 or v[12]>1 or v[9]>ETA
            or v[8]+(v[9]>0 and BATCH or 0)>24*(1+v[10])
            or (v[3]==0 and v[8]+v[9]+v[10]+v[11]+v[12]>0) then error("Bad stock record",0) end
        if v[1]>1000000 or (v[3]>0 and v[1]==0) or v[4]>#t.crew or v[5]>t.cap*(1+v[12]) or v[6]>=PERIOD
            or ((v[3]==0 or v[4]==0) and (v[4]+v[5]+v[6]+v[7]>0)) then error("Bad business record",0) end
    end
    return {key=key,raw=raw,id=id,i=index,n=v[1],total=v[2],fee=v[3],staff=v[4],
        safe=v[5],seconds=v[6],collected=v[7],track=t,stock=v[8],eta=v[9],space=v[10],gear=v[11],vault=v[12]}
end
-- Only overview pages may skip a damaged or unresolved shop. Every action
-- still uses a strict read or compares its exact original ledger.
local function overview(id,index)
    local ok,r=pcall(read,id,index)
    if ok then return r end
end
local function encode(r)
    return table.concat({"w3",r.n,r.total,r.fee,r.staff,r.safe,r.seconds,r.collected,
        r.stock,r.eta,r.space,r.gear,r.vault},",")
end
local function payroll(r)
    local gross,wages=0,0
    for i=1,r.staff do
        local hire=r.track.crew[i]
        gross+=hire[3];wages+=hire[4]
    end
    gross+=math.floor((gross-wages)*r.gear/4)
    return gross-wages,gross,wages
end
-- A batch is indivisible. A prepaid truck can still unload during a hold.
local function needsCollection(r)
    return r.staff>0 and ceiling(r)-r.safe<payroll(r)
end
local function status(r)
    if r.staff==0 then return "Hire staff" end
    if needsCollection(r) then return "Collect profit" end
    if r.stock<r.staff then return "Out of stock" end
    return "Trading"
end
local function pay(r,route)
    local _,bonus=tier(r.n)
    return route[2]+bonus+(r.fee>0 and r.track.bonus or 0)
end
-- Shift definitions. Each ticket contains a brief, an ordered list of
-- choice indices and an optional precision step. Empty lists start on the dial.
local shifts={
    {id="deli",name="Food service",site=tracks[1].desk,inside=tracks[1],radius=3,
     anim=0x2380A8BF,pay=45,tip=4,verb="PACK",hint="Pack each order from left to right",
     choices={"Wrap","Slaw","Fries"},tickets={
        {"Wrap + fries",{1,3}},{"Slaw + wrap",{2,1}},{"Fries + wrap + slaw",{3,1,2}},
        {"Two wraps + slaw",{1,1,2}},{"Slaw + fries",{2,3}}}},
    {id="dock",name="Warehouse",site={"Paper Boys dispatch",-1009,2919.3,10.06},radius=3.25,
     anim=0xA1784D18,pay=51,tip=4,verb="SORT",hint="Sort the parcels in label order",
     choices={"Bay A / North","Bay B / Local","Bay C / South"},tickets={
        {"South / Local",{3,2}},{"North / South",{1,3}},{"Local / North / Local",{2,1,2}},
        {"North / Local / South",{1,2,3}},{"South / North / North",{3,1,1}}}},
    {id="survey",name="Construction",site={"Belville sidewalk",-1322.81,2895.01,10.42},radius=3,
     anim=0xD5BA327D,pay=57,tip=5,verb="MARK",hint="Set each height and mark in green",
     choices={},tickets={{"Level the tripod",{},"Level",meter=5,unit="ticks"},{"Set curb height",{},"Set height",meter=7,unit="cm"},
        {"Mark the grade",{},"Mark grade",meter=3,unit="cm"}},ordered=true},
    {id="bar",name="Bartender",site={"Tankard outdoor bar",-2026.1,3916.8,24.44},radius=3.5,
     anim=0x34609DAC,pay=54,tip=5,verb="MIX",hint="Choose mixer, measure and pour",
     choices={"Lime","Soda","Ginger"},tickets={
        {"Ginger highball",{3},"Pour",meter=4,unit="oz"},{"Lime cooler",{1},"Pour",meter=6,unit="oz"},
        {"Club soda",{2},"Pour",meter=8,unit="oz"},{"Lime + ginger fizz",{1,3},"Pour",meter=5,unit="oz"}}},
    {id="garage",name="Mechanic",site={"Xero Belville service",-1421.14,2515.42,13.74},radius=4,
     anim=0xA1784D18,pay=66,tip=5,verb="REPAIR",hint="Pick tool, set gauge and test",
     ordered=true,choices={"Socket wrench","Polisher","Multimeter"},tickets={
        {"Engine diagnostics",{3},"Test charge",meter=4,unit="ticks"},{"Loose body panel",{1},"Set torque",meter=7,unit="ticks"},
        {"Dirty paintwork",{2},"Buff",meter=5,unit="ticks"}}}
}
local function history(id,job)
    local key="shift1_"..id.."_"..job.id
    local raw=vise.storage.get(key)
    local n,total,perfect=0,0,0
    if raw~=nil and raw~="" then
        if type(raw)~="string" then return end
        local a,b,c=raw:match("^s1,(%d+),(%d+),(%d+)$")
        if not a then return end
        n,total,perfect=tonumber(a),tonumber(b),tonumber(c)
        if n>=1000000 or total>2147483647 or perfect>n then return end
    end
    return {id=id,key=key,raw=raw,n=n,total=total,perfect=perfect,track=job.inside}
end
local function nextTicket(m)
    local j=m.job
    local t=j.tickets[(m.seed+m.round-1)%#j.tickets+1]
    m.ticket=t
    m.part=1
    m.pick=1
    m.clean=true
    m.center=({.30,.71,.49})[(m.seed+m.round-1)%3+1]
    m.width=.145-.018*m.round
    m.phase=0
    m.cursor=0
    m.options=t.sets and t.sets[1] or j.choices
    m.level=t.meter and (t.meter+5)%11 or 0
    m.adjusting=t.meter~=nil and #t[2]==0
    m.dial=not m.adjusting and #t[2]==0
end
function Work.new(env)
    local Nav,Bank,check,page,say=env.nav,env.bank,env.check,env.page,env.say
    local flow=env.flow.new("Daybook",{auto_cleanup_on_unload=false})
    local tracker=Nav.BlipTracker.new()
    local api={}
    local active=nil
    local function free()
        return env.native("VISE::_IS_MISSION_ACTIVE","->b")==false
            and env.native("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")==false
            and env.native("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")==false
    end

    local panel
    local function dismiss()
        local m=panel
        panel=nil
        if m and m.game and m.requested and m.ped==env.ped() and free()
            and env.native("PED::IS_PED_USING_SCENARIO_HASH","h,u32->b",m.ped,m.job.anim)==true then
            env.native("PED::_TERMINATE_PED_SCENARIO_PROPS","h->",m.ped)
            env.native("TASK::CLEAR_PED_TASKS_IMMEDIATELY","h,b,b->",m.ped,false,false)
        end
    end
    local function inside(t,x,y,z)
        local d=t.desk
        if (x-d[2])^2+(y-d[3])^2>3.4^2 or math.abs(z-d[4])>1.8 then return false end
        local p=env.ped()
        if not p then return false end
        local room=env.native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p)
        return room and room>0 and room==env.native("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",d[2],d[3],d[4])
    end
    local function controlled()
        local p=env.ped()
        return p and free() and env.native("ENTITY::IS_ENTITY_DEAD","h->b",p)==false
            and env.native("CAMERA::IS_SCREEN_FADED_IN","->b")==true
    end
    -- Only materialize this character's staff in the streamed shop.
    -- Reuse the pet system's guarded item-set query. A queued spawn is not
    -- a handle: exclude existing matches, then require a new mission ped.
    -- Existing scenarios: stand_shopkeeper, stand_cellphone,
    -- stand_clipboard_inventory and stand_tablet.
    local stations={
        {{"s_f_x_aa_foodtruckstaff_00",-1324,2903.5,165,0x2380A8BF},
         {"s_m_x_aa_deliverydriverfood_00",-1321,2902.3,130,0xA98783F1}},
        {{"s_m_x_aa_genmechanic_00",-1313,2902,205,0xD5BA327D},
         {"s_f_x_aa_factoryworker_00",-1309,2902,145,0x671519D0}}
    }
    local cast,delay={},{}
    local pending,shop,operator=nil,nil,nil
    local scan=0
    local function ours(a)
        return a.h and a.h~=env.ped() and env.exists(a.h,a.hash)
            and env.native("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",a.h)==true
    end
    local function retire(a)
        if ours(a) then
            env.native("PED::DELETE_PED","buf->",buffer.fromstring(a.h))
            vise.log("TC Staff | released "..a.name.." gone="..tostring(not env.exists(a.h,a.hash)))
        end
        cast[a.k]=nil
    end
    local function releaseModel(a)
        env.native("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",a.hash)
        pending=nil
    end
    local function dismissStaff()
        if pending then
            if pending.sent then
                local h=env.findPed(pending,1.65)
                if h then pending.h=h;retire(pending) end
            end
            releaseModel(pending)
        end
        for _,a in pairs(cast) do retire(a) end
        delay={};shop=nil;operator=nil
    end
    function api.shutdown()
        api.dutyReset()
        dismissStaff()
        api.stop()
        api.flushField()
    end
    local function here()
        local ok,x,y,z=Nav.player_coords()
        if not ok then return end
        for i,t in ipairs(tracks) do
            local d=t.desk
            if (x-d[2])^2+(y-d[3])^2<12^2 and math.abs(z-d[4])<2 and controlled() then
                local room=env.native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",env.ped())
                if room and room>0 and room==env.native("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",d[2],d[3],d[4]) then
                    local id=Bank.owner()
                    if id then return i,id,room end
                end
            end
        end
    end
    local function space(a)
        local spot={a.x,a.y,a.z}
        return env.native("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",a.x,a.y,a.z)==a.room
            and env.nearby(spot,1,1.1)==0 and env.nearby(spot,3,.45)==0
    end
    local function request(i,k,room)
        local s=stations[i][k]
        local hash=string.lower(env.model(s[1]))
        if env.native("STREAMING::IS_MODEL_VALID","u64->b",hash)~=true then return end
        local a={k=k,room=room,name=tracks[i].crew[k][1],hash=hash,x=s[2],heading=s[4],task=s[5],age=0}
        -- Keep the alternate position deeper in the room and off the entry path.
        for _,y in ipairs({s[3],s[3]+1.2}) do
            local f=env.floor(s[2],y,10.42)
            if f and math.abs(f-10.42)<=.16 then
                a.y=y;a.z=f+.94
                if space(a) then a.point={a.name,a.x,a.y,a.z};break end
            end
        end
        if not a.point then return end
        env.native("STREAMING::REQUEST_MODEL","u64->",hash)
        pending=a
    end
    local function spawnTick(a,dt)
        a.age+=dt
        if a.age>8 then
            vise.log("TC Staff | timeout "..a.name)
            releaseModel(a);return
        end
        if not a.sent then
            if not env.native("STREAMING::HAS_MODEL_LOADED","u64->b",a.hash) then return end
            local i,id=here()
            local h,ok=env.findPed(a,6)
            if i~=shop or id~=operator or not ok or h or not space(a) then releaseModel(a);return end
            if env.native("VISE::_CREATE_PED","u64,v3,f32->i32",a.hash,a.x,a.y,a.z-.84,a.heading)~=1 then releaseModel(a);return end
            a.sent=true;a.age=0;return
        end
        a.h=env.findPed(a,1.65)
        if not ours(a) then return end
        releaseModel(a)
        local i,id=here()
        if i~=shop or id~=operator then retire(a);return end
        cast[a.k]=a
        env.native("ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY","h,b->b",a.h,false)
        env.native("ENTITY::SET_ENTITY_VISIBLE","h,b->",a.h,true)
        env.native("ENTITY::SET_ENTITY_ALPHA","h,i32,b->",a.h,255,false)
        env.native("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",a.h,true)
        env.native("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",a.h,a.task,-1,true,0,0,false)
        vise.log("TC Staff | arrived "..a.name.." model="..a.hash)
    end
    local function staffTick(dt)
        if pending then spawnTick(pending,dt) end
        scan+=dt
        if scan<.75 then return end
        local elapsed=scan;scan=0
        local i,id,room=here()
        if i~=shop or id~=operator then
            if pending and pending.sent then return end
            dismissStaff();shop=i;operator=id
        end
        if not i then return end
        local ok,r=pcall(read,id,i)
        if not ok then dismissStaff();return end
        for k,a in pairs(cast) do
            local owned=ours(a)
            if owned then
                local x,y,z=env.native("ENTITY::GET_ENTITY_COORDS","h,b->v3",a.h,true)
                if x and y and z then
                    a.point[2],a.point[3],a.point[4]=x,y,z
                end
            end
            if k>r.staff or not owned or (a.x-a.point[2])^2+(a.y-a.point[3])^2>2.5^2 or env.native("ENTITY::IS_ENTITY_DEAD","h->b",a.h)~=false
                or env.native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",a.h)~=room then
                retire(a);delay[k]=10
            elseif not a.report and a.age+elapsed>=2 then
                a.report=true
                vise.log("TC Staff | on floor "..a.name.." room="..room.." visible="..tostring(env.native("ENTITY::IS_ENTITY_VISIBLE","h->b",a.h)).." task="..tostring(env.native("TASK::PED_HAS_USE_SCENARIO_TASK","h->b",a.h)))
            else a.age+=elapsed end
        end
        for k=1,r.staff do
            delay[k]=(delay[k] or 0)-elapsed
            if not cast[k] and not pending and delay[k]<=0 then
                delay[k]=8
                request(i,k,room)
            end
        end
    end
    -- Only count time observed on this character's running game timer.
    -- Save every 30 eligible seconds, on character changes and on observed saves.
    local sample,previous,owner=0,nil,nil
    local carried,source={},{}
    -- Operating conditions sampled from the same eligible seconds as payroll.
    -- A fresh session starts with zero observations, never fabricated history.
    local observed={}
    function api.performance(r)
        local u=supplies[r.i]
        local net=payroll(r)
        local pickup=net-r.staff*u.unit
        local order=pickup-r.staff*u.carrier
        local dispatch=pickup-r.staff*r.track.routes[1][2]/BATCH
        local s=observed[r.key] or {}
        local safeRuns=net>0 and math.floor((ceiling(r)-r.safe)/net) or 0
        local stockRuns=r.staff>0 and math.floor(r.stock/r.staff) or 0
        local queued=owner==r.id and source[r.i]==r.raw and (carried[r.i] or 0) or 0
        local left=math.max(0,math.min(stockRuns,safeRuns)*PERIOD-r.seconds-queued)
        return {pickup=pickup,order=order,dispatch=dispatch,seconds=PERIOD,left=left,
            safeRuns=safeRuns,stockRuns=stockRuns,
            trading=s.Trading or 0,empty=s["Out of stock"] or 0,full=s["Collect profit"] or 0,unstaffed=s["Hire staff"] or 0}
    end
    local function accrue(id,index,seconds,flush)
        local r=read(id,index)
        local state=status(r)
        if r.fee>0 and seconds>0 then
            local s=observed[r.key] or {}
            observed[r.key]=s
            s[state]=(s[state] or 0)+seconds
        end
        if r.eta==0 and state~="Trading" then carried[index]=nil;return end
        local elapsed=(carried[index] or 0)+seconds
        source[index]=r.raw
        carried[index]=elapsed
        -- VISE may refuse writes during unload. Save shipment progress while
        -- the script is live, retaining the normal cadence for steady payroll.
        local checkpointAt=r.eta>0 and math.min(r.eta,5) or 30
        if elapsed<1 or (not flush and elapsed<checkpointAt and elapsed+r.seconds<PERIOD) then return end
        local whole=math.floor(elapsed)
        -- A shipment ending a shortage only earns time after its arrival.
        local trading=status(r)=="Trading"
        local arrived=r.eta>0 and r.eta<=whole
        local credit=trading and whole or (arrived and whole-r.eta or 0)
        r.eta=math.max(0,r.eta-whole)
        if arrived then r.stock+=BATCH end
        if status(r)=="Trading" then r.seconds+=credit end
        local spent=false
        if r.seconds>=PERIOD then
            r.stock-=r.staff
            r.safe+=payroll(r)
            r.seconds-=PERIOD
            spent=true
        end
        if vise.storage.get(r.key)==r.raw and Bank.write(r.key,encode(r)) then
            carried[index]=elapsed-whole
            if arrived then say(r.track.company.." / "..BATCH.." delivered. Stock "..r.stock) end
            if spent and needsCollection(r) then say(r.track.company.." / Collect profit to resume sales")
            elseif spent and r.stock<r.staff then say(r.track.company.." / Restock to resume sales")
            elseif spent and r.stock<4 and r.stock+r.staff>=4 then say(r.track.company.." / Low stock: "..r.stock) end
        else
            carried[index]=nil
            error("Could not verify payroll",0)
        end
    end
    -- Flush only whole seconds already observed for the outgoing inventory.
    -- Checkpoint during gameplay. Sales and arrivals run in accrue as soon as
    -- they are due, so a partial checkpoint can only advance these clocks.
    local function checkpoint(index)
        local whole=math.floor(carried[index] or 0)
        if whole<1 then return end
        local r=read(owner,index)
        if r.raw~=source[index] or r.fee==0 then return end
        if r.eta>0 then
            if whole>=r.eta then return end
            r.eta-=whole
        end
        if status(r)=="Trading" then
            if r.seconds+whole>=PERIOD then return end
            r.seconds+=whole
        end
        if vise.storage.get(r.key)==r.raw then
            check(Bank.write(r.key,encode(r)),"Could not verify business checkpoint")
        end
    end
    local function flushClocks()
        if not owner then return end
        for i=1,#tracks do
            local ok,msg=pcall(checkpoint,i)
            if not ok then vise.log("TC Work | checkpoint "..i.." skipped: "..tostring(msg)) end
        end
        carried,source={},{}
    end
    -- Storage writes can be refused in VISE unload callbacks. Observe story
    -- saves while the script is live. Only poll with uncommitted trade time.
    local poll=0
    local function businessTick(dt)
        sample+=dt
        poll+=dt
        if sample<1 then
            if poll>=.2 and owner and next(carried) then
                poll=0
                if env.native("MISC::_IS_SAVE_IN_PROGRESS","->b")==true then
                    flushClocks()
                    sample=0;previous=nil
                end
            end
            return
        end
        poll=0
        local real=sample
        sample=0
        local now=env.native("MISC::GET_GAME_TIMER","->i32")
        local last=previous
        previous=now
        if not now or not last or now<=last or now-last>3500 or not controlled() then return end
        local id=Bank.owner()
        if owner~=id then flushClocks();owner=id;return end
        if not id or panel then return end
        local saving=env.native("MISC::_IS_SAVE_IN_PROGRESS","->b")
        if saving==true then flushClocks() end
        if saving~=false then return end
        for i=1,#tracks do
            local ok,why=pcall(accrue,id,i,math.min(real,(now-last)/1000))
            if not ok and not api.warned then api.warned=true;vise.log("TC Work | "..tostring(why)) end
        end
    end
    local function menu(where,id,items,fn,at)
        check(not panel,"Finish the other interaction")
        local rows={}
        for j,v in ipairs(items) do
            rows[j]=type(v)=="string" and {text=v,enabled=true} or v
        end
        panel={where=where,id=id,rows=rows,fn=fn,t=0,held=true,at=at or 1,
            title=where[1],tip=active and active.label or "Business account / BuckMe"}
    end
    function api.panel() return panel end
    local function atStop(where,id)
        local ok,x,y,z=Nav.player_coords()
        if not ok or not env.standing(env.ped()) or not free() or Bank.owner()~=id then return false end
        local _,_,spot=api.target(x,y,z)
        return spot==where
    end
    function api.updateMenu(dt,paused,phoneOpen)
        local m=panel
        if not m then return false end
        -- A call may open the native phone in the middle of any ticket.
        -- Never send call controls to the ticket or consume its time limit.
        if phoneOpen and not paused and m.game and not m.dance and active and active.job
            and env.ped()==m.ped and atStop(m.where,m.id) then
            if not m.onCall then vise.log("TC Work | ticket suspended for phone") end
            m.onCall=true;m.held=true
            return true
        end
        if m.onCall then
            m.onCall=nil
            vise.log("TC Work | phone closed, resuming ticket")
        end
        paused=paused or phoneOpen
        m.t+=dt
        if m.game then
            local input=env.controls()
            local action=not m.held and input or 0
            m.held=input~=0
            if m.dance then
                local ok,why=pcall(api.beat,m,action,paused)
                if not ok then api.stop();say(tostring(why)) end
            else api.shiftInput(m,action,dt,paused) end
            return true
        end
        if paused or m.t>45 or not atStop(m.where,m.id) then dismiss();return true end
        local input=env.controls()
        local action=not m.held and input or 0
        m.held=input~=0
        if action==1 then dismiss()
        elseif action==2 or action==3 then
            repeat m.at=(m.at-1+(action==2 and -1 or 1))%#m.rows+1 until m.rows[m.at].enabled
            m.t=0
        elseif action==4 and m.rows[m.at].enabled then
            dismiss()
            m.fn(m.at)
        end
        return true
    end
    api.dismiss=dismiss
    local function valid(r)
        check(Bank.account==r.id and Bank.owner()==r.id,"Reopen Work with the same character")
        check(vise.storage.get(r.key)==r.raw,"Work history changed. Reopen Work.")
        check(free(),"Return to free roam")
    end
    local function settle(r,delta,label,a)
        check(r.n<=1000000 and Bank.valid(r.total),"Work record full")
        Bank.settle(encode(r),delta,r.key,r.raw,label,a)
        env.refresh()
    end
    local function clearRoute()
        tracker:cleanup()
    end
    local function routeTo()
        local a=active
        check(a and flow:is_running(),"Shift ended. Reopen Work.")
        local s=a.receipt or a.dest
        local d=a.indoor and a.r.track.front or {s[2],s[3],s[4]}
        clearRoute()
        local marker=tracker:add_coord_blip(d[1],d[2],d[3])
        local gps=tracker:start_gps_route(3,d[1],d[2],d[3])
        vise.log("TC Work | "..a.step.." "..s[1].." gps="..tostring(gps).." marker="..tostring(marker))
        check(gps or marker,"Route unavailable. Reopen Work.")
        say(a.label.." / "..s[1]..(a.ryde and ". Park at the marker." or a.indoor and ". Go inside." or ". Approach on foot."))
    end
    local function arrive()
        local a=active
        local index=a.route[a.step+2]
        a.indoor=(a.freight and a.step==2) or (a.step==1 and (index==1 or index==3))
        a.dest=a.indoor and a.r.track.desk or shops[index]
        local s=a.dest
        a.label=a.freight and (a.step==1 and "LOAD SUPPLIES" or "RECEIVE STOCK") or a.r.track.actions[a.step]
        a.zone=Nav.ZoneWatch.new(s[2],s[3],s[4],11,13,{use_2d=true,max_dz=4})
        routeTo()
    end
    flow:state("collect",{on_enter=arrive,on_exit=clearRoute})
    flow:state("visit",{on_enter=arrive,on_exit=clearRoute})
    -- Only the current stop is streamed. Requests are asynchronous, so no
    -- cleanup is allowed without a model, position and ownership match.
    do
        local jobs={
            deli={counter=true,prop="prop_am_paper_bag_01a",carry="TAKE BAG",role="Customer",action="SERVE ORDER",
                scenario=0xC6315488,people={"s_f_x_aa_factoryworker_00","s_m_x_aa_postalworker_00","s_m_x_aa_constructionworker_00"}},
            dock={prop="prop_am_box_cardboard_01a",carry="LIFT CARTON",role="Loader",action="PASS CARTON",
                scenario=0xC6315488,people={"s_m_x_aa_postalworker_00","s_f_x_aa_factoryworker_00"}},
            survey={prop="prop_am_roadcone_01a",role="Foreman",action="VERIFY GRADE",
                scenario=0xC6315488,people={"s_m_x_aa_constructionworker_00","s_f_x_aa_factoryworker_00"}},
            garage={prop="prop_am_toolbox_01a",role="Mechanic",action="SIGN WORK ORDER",
                scenario=0xC6315488,people={"s_m_x_aa_genmechanic_00","s_m_x_aa_constructionworker_00"}},
            bar={counter=true,prop="prop_am_cup_plastic_01a",carry="TAKE DRINK",role="Patron",action="SERVE DRINK",
                scenario=0xC6315488,people={"s_f_x_aa_foodtruckstaff_00","s_m_x_aa_postalworker_00","s_f_x_aa_factoryworker_00"}},
            parcel={carry="LIFT PARCEL",vehicle="speedo",label="Speedo",prop="prop_am_box_cardboard_01a",
                action="HAND OVER PARCEL",role="Customer",scenario=0xA98783F1,
                people={"s_f_x_aa_foodtruckstaff_00","s_m_x_aa_postalworker_00","s_f_x_aa_factoryworker_00"}},
            road={vehicle="bison",label="Bison",prop="prop_am_roadcone_01a",
                action="SUBMIT READING",role="Survey lead",scenario=0xD5BA327D,
                people={"s_m_x_aa_constructionworker_00","s_f_x_aa_factoryworker_00"}},
            line={vehicle="burrito",label="Burrito",prop="prop_am_toolbox_01a",
                action="SIGN OFF REPAIR",role="Technician",scenario=0x671519D0,
                people={"s_m_x_aa_genmechanic_00","s_m_x_aa_constructionworker_00"}}
        }
        local function log(s) vise.log("TC Field | "..s) end
        local call=env.native
        local function request(name)
            local hash=string.lower(env.model(name))
            if call("STREAMING::IS_MODEL_VALID","u64->b",hash)~=true then return end
            call("STREAMING::REQUEST_MODEL","u64->",hash)
            return {hash=hash,name=name,held=true}
        end
        local function release(p)
            if p and p.held then
                call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",p.hash)
                p.held=nil
            end
        end
        local function object(p)
            local h=call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE","v3,f32,u64,u64,b->h",p.x,p.y,p.z,.5,p.hash,0,true)
            if env.exists(h,p.hash) and call("ENTITY::IS_ENTITY_AN_OBJECT","h->b",h)==true
                and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)==true
                and call("ENTITY::IS_ENTITY_ATTACHED","h->b",h)==false then
                local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
                if x and (x-p.x)^2+(y-p.y)^2+(z-p.z)^2<.13^2 then return h end
            end
        end
        local packed={}
        -- A streaming skeleton can reorder its bones. Verify the elbow,
        -- wrist and knuckle pattern instead of pinning a fixed player index.
        local function hand(h)
            local function at(i)
                local x,y,z=call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE","h,i32->v3",h,i)
                return x and {x,y,z}
            end
            local function gap(a,b)
                if not a or not b then return 99 end
                return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)
            end
            local function match(i)
                local a,b=at(i-1),at(i)
                local d=gap(a,b)
                if d<.18 or d>.39 or gap(b,at(i+1))>.065 or gap(b,at(i+6))>.07 then return end
                local f=gap(b,at(i+8))
                if f<.061 or f>.17 or gap(b,at(i+14))>.073 or gap(b,at(i+21))>.077 then return end
                return i+8
            end
            local id=match(342) or match(117)
            if id then return id end
            for i=75,180 do
                local k=match(i)
                if k then return k end
            end
        end
        local function mine(g)
            return g and g.h and g.sent and env.exists(g.h,g.hash)
                and call("ENTITY::IS_ENTITY_AN_OBJECT","h->b",g.h)==true
                and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",g.h)==true
        end
        local function bound(g)
            return mine(g) and g.holder and call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",g.h,g.holder)==true
        end
        local function removeCargo(g)
            if not mine(g) then return end
            if bound(g) then call("ENTITY::DETACH_ENTITY","h,b,b->",g.h,false,false) end
            if call("ENTITY::IS_ENTITY_ATTACHED","h->b",g.h)==false then
                call("OBJECT::DELETE_OBJECT","buf->",buffer.fromstring(g.h))
                g.wait=.5;table.insert(packed,g)
            end
        end
        local function carry(g,h,who)
            if not mine(g) or not h then return false end
            local bone=hand(h)
            if not bone then log("no verified grip for "..who);return false end
            if g.holder then
                if not bound(g) then return false end
                call("ENTITY::DETACH_ENTITY","h,b,b->",g.h,false,false)
            elseif object(g)~=g.h then return false end
            if call("ENTITY::IS_ENTITY_ATTACHED","h->b",g.h)~=false then return false end
            g.handled=true;g.holder=h
            call("ENTITY::SET_ENTITY_VISIBLE","h,b->",g.h,true)
            call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",g.h,false)
            call("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",g.h,false,false,false)
            call("ENTITY::ATTACH_ENTITY_TO_ENTITY","h,h,i32,v3,v3,b,b,b,b,i32->",g.h,h,bone,0,0,0,0,0,0,false,false,false,false,2)
            log("grip "..who.." "..g.name.." bone="..bone.." attached="..tostring(bound(g)))
            return true
        end
        local function clearAsset(p)
            if not p then return end
            release(p)
            if not p.sent then return end
            if p.handled then removeCargo(p);return end
            if p.gear then
                local h=object(p)
                if h and (not p.h or h==p.h) then
                    call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,false)
                    call("OBJECT::DELETE_OBJECT","buf->",buffer.fromstring(h))
                    p.h=h;p.wait=.5
                    table.insert(packed,p)
                end
            else
                if not p.h then p.h=env.findPed(p,1.4) end
                if ours(p) then
                    call("PED::DELETE_PED","buf->",buffer.fromstring(p.h))
                    log("dismissed "..p.name.." gone="..tostring(not env.exists(p.h,p.hash)))
                end
            end
        end
        local late={}
        local function retireAsset(p)
            if not p then return end
            if p.sent and not p.h then
                p.ttl=8;table.insert(late,p)
            else clearAsset(p) end
        end
        function api.pack(a,advanceLine)
            local s=a.siteWork
            a.siteWork=nil
            if not advanceLine and a.waiting then
                for _,w in ipairs(a.waiting) do retireAsset(w) end
                a.waiting=nil;a.counter=nil;a.queued=nil
            end
            local e=a.exchange
            if e and e.acting and free() and env.ped()==e.p and call("PED::IS_PED_USING_SCENARIO_HASH","h,u32->b",e.p,0xD09D982D)==true then
                call("TASK::CLEAR_PED_TASKS_IMMEDIATELY","h,b,b->",e.p,false,false)
            end
            a.fix=nil;a.lift=nil;a.van=nil;a.exchange=nil;a.carrying=nil;a.complete=nil
            a.remaining=nil
            if s then retireAsset(s.gear);retireAsset(s.person) end
        end
        local function freePoint(p,d,s)
            if s.booth then local b=s.booth;p.x,p.y,p.z,p.heading=b[1],b[2],b[3]+.94,b[4];return true end
            -- Paper Boys has a raised loading apron immediately behind the walk.
            -- Stay along its flat edge. Try the opposite end if occupied.
            local dock=s.spec==jobs.dock
            -- Separate the pickup and handoff circles so passing a carton
            -- requires carrying it, while staying inside the dispatch area.
            local r=dock and (p.gear and 2.15 or 2.55) or (p.gear and 1.1 or (s.indoor and 1.65 or 2.35))
            for i=0,7 do
                local angle=(i+(p.gear and 3 or 0)+s.offset)*math.pi/4
                if dock then
                    -- The worker may finish at the next pickup. Try a second
                    -- point nearer dispatch before switching to sign-off.
                    if i>=4 then break end
                    if i>=2 then r=p.gear and 1.23 or 1.95 end
                    angle=((p.gear and 1 or 0)+i%2)*math.pi
                end
                if p.slot and s.person and s.person.x then
                    local start=math.atan2(s.person.y-d[3],s.person.x-d[2])
                    local direction=p.slot%2==0 and 1 or -1
                    angle=start+direction*({1,-1,2,-2,3,-3,4,0})[i+1]*math.pi/4
                end
                local u,v=d[2]+r*math.cos(angle),d[3]+r*math.sin(angle)
                local z=env.floor(u,v,d[4]-.94)
                if not z or math.abs(z+.94-d[4])>(dock and .18 or .5) then continue end
                local room=call("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",u,v,z+.8)
                if not room or (s.indoor and (room==0 or room~=call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",env.ped()))) or (not s.indoor and room~=0) then continue end
                local at={u,v,z+.75}
                if env.nearby(at,1,p.gear and .9 or 1.15)>0 or env.nearby(at,2,2)>0 or env.nearby(at,3,.62)>0 then continue end
                if call("PATH::IS_POINT_ON_ROAD","v3->b",u,v,z+.15)==true then continue end
                if p.gear and s.person and s.person.x and (u-s.person.x)^2+(v-s.person.y)^2<1.5^2 then continue end
                p.x,p.y,p.z=u,v,z+(p.gear and .035 or .94)
                p.heading=math.atan2(u-d[2],d[3]-v)
                return true
            end
        end
        local function materialize(p,a,s)
            if not p or p.h or not p.held then return end
            if s.age>7 then
                if p.slot then release(p) else retireAsset(p);if p.gear then s.gear=nil else s.person=nil end end
                return
            end
            if p.sent then
                if p.gear then
                    p.h=object(p)
                    if not p.h then return end
                    call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",p.h,true)
                    if s.spec.counter then call("ENTITY::SET_ENTITY_VISIBLE","h,b->",p.h,false) end
                else
                    p.h=env.findPed(p,1.5)
                    if not ours(p) then p.h=nil;return end
                    if not s.booth then call("ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY","h,b->b",p.h,false) end
                    call("ENTITY::SET_ENTITY_VISIBLE","h,b->",p.h,true)
                    call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",p.h,true)
                    if not s.booth then call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",p.h,s.spec.scenario,-1,true,0,0,false) end
                end
                release(p)
                log("ready "..p.name.." visible="..tostring(call("ENTITY::IS_ENTITY_VISIBLE","h->b",p.h)))
                return
            end
            if not call("STREAMING::HAS_MODEL_LOADED","u64->b",p.hash) then return end
            if not freePoint(p,s.origin,s) then release(p);return end
            local code
            if p.gear then
                if object(p) then release(p);return end
                code=call("VISE::_CREATE_OBJECT","u64,v3,b->i32",p.hash,p.x,p.y,p.z,false)
            else
                local h,ok=env.findPed(p,7)
                if h or not ok then release(p);return end
                code=call("VISE::_CREATE_PED","u64,v3,f32->i32",p.hash,p.x,p.y,p.z-.84,p.heading)
            end
            if code==1 then p.sent=true else release(p) end
        end
        -- Counter service owns only this shift's waiting customers. The front
        -- person and each waiting person keep the same verified spawn handle.
        local function promote(a,s)
            if not a.waiting then return end
            while #a.waiting>0 do
                local p=table.remove(a.waiting,1)
                if ours(p) and call("ENTITY::IS_ENTITY_DEAD","h->b",p.h)==false then
                    s.person=p
                    log("queue next "..a.job.id.." ticket="..a.step.." slot="..p.slot)
                    local b=a.counter
                    if b and env.nearby({b.x,b.y,b.z},1,.85)==0 and env.nearby({b.x,b.y,b.z},2,2)==0 then
                        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY","h,b,b->",p.h,false,false)
                        call("TASK::TASK_GO_TO_COORD_ANY_MEANS","h,v3,f32,h,b,u32,f32->",p.h,b.x,b.y,b.z-.9,1.0,string.rep(string.char(0),16),false,0,0)
                        p.move=0
                    end
                    return
                end
                retireAsset(p)
            end
        end
        local function lineTick(a,s,dt)
            if not s.spec.counter then return end
            local p=s.person
            if not p or not ours(p) then return end
            a.counter=a.counter or {x=p.x,y=p.y,z=p.z}
            if p.move then
                p.move+=dt
                local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",p.h,true)
                if x and math.abs(z-s.origin[4])<1.6 and (x-s.origin[2])^2+(y-s.origin[3])^2<3.3^2 then
                    p.x,p.y,p.z=x,y,z
                end
                local b=a.counter
                if (p.x-b.x)^2+(p.y-b.y)^2<.55^2 or p.move>5 or a.finished then
                    log("queue approach "..a.job.id.." distance="..string.format("%.1f",math.sqrt((p.x-b.x)^2+(p.y-b.y)^2)))
                    p.move=nil
                    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",p.h,s.spec.scenario,-1,true,0,0,false)
                end
            end
            if not a.waiting then
                a.waiting={}
                for k=a.step+1,3 do
                    local pool=s.spec.people
                    local w=request(pool[(k-1+a.r.n)%#pool+1])
                    if w then w.slot=k;table.insert(a.waiting,w) end
                end
            end
            local ready=0
            for _,w in ipairs(a.waiting) do
                if not w.h and w.held then
                    materialize(w,a,s)
                    if w.sent and not w.h then break end
                end
                if ours(w) then
                    ready+=1
                    if not w.counted then
                        w.counted=true
                        log("queue waiting "..a.job.id.." slot="..w.slot)
                    end
                end
            end
            a.queued=ready
        end
        local function contact(a)
            local s=a.siteWork
            local p=s and s.person
            if not p or not ours(p) or call("ENTITY::IS_ENTITY_DEAD","h->b",p.h)~=false then return end
            local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",p.h,true)
            if x and (x-p.x)^2+(y-p.y)^2<2^2 and math.abs(z-p.z)<1.6 then return {s.spec.role,x,y,z} end
        end
        local function rear(a)
            local v=a.loan
            if a.job.id~="parcel" or not v or not v.confirmed or not env.exists(v.h,v.hash)
                or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",v.h)~=true
                or call("ENTITY::IS_ENTITY_DEAD","h->b",v.h)~=false
                or (call("ENTITY::GET_ENTITY_SPEED","h->f32",v.h) or 1)>.12
                or call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",v.h,-1)~=true then return end
            local x,y,z=call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",v.h,0,-3.45,0)
            if not x or (x-a.dest[2])^2+(y-a.dest[3])^2>24^2 or math.abs(z-a.dest[4])>3 then return end
            return {"Speedo",x,y,z}
        end
        local function loadVan(a,g)
            local b=rear(a)
            if not b then return end
            local f=env.floor(b[2],b[3],b[4])
            if not f or math.abs(f-b[4])>1.4 or env.nearby({b[2],b[3],f+.95},2,1.6)>0
                or env.nearby({b[2],b[3],f+.95},3,.65)>0 then return end
            local van=a.loan.h
            call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",g.h,false)
            call("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",g.h,false,false,false)
            call("ENTITY::ATTACH_ENTITY_TO_ENTITY","h,h,i32,v3,v3,b,b,b,b,i32->",g.h,van,-1,0,-1.75,.18,0,0,0,false,false,false,false,2)
            g.handled=true;g.holder=van
            b[4]=f+.94
            a.van=true
            log("loaded Speedo attached="..tostring(bound(g)))
            return b
        end
        local function mark(a,t)
            clearRoute()
            if t then tracker:add_coord_blip(t[2],t[3],t[4]) end
        end
        local function guide(a)
            local spec=jobs[a.job.id]
            a.receipt=contact(a)
            mark(a,a.receipt or a.dest)
            a.label=a.receipt and spec.action or "CONFIRM AT MARKER"
            log("next "..a.label)
        end
        function api.receipt(a,m)
            dismiss()
            a.finished=m
            a.bonus=m.bonus
            local s=a.siteWork
            local g=s and s.gear
            if a.job.id=="garage" and api.workOrder(a) then return end
            if s and s.spec.carry and g and g.h and object(g)==g.h and contact(a) then
                a.lift=true
                if s.spec.counter then
                    a.receipt={"Counter",a.dest[2],a.dest[3],s.origin[4]}
                else
                    a.receipt=loadVan(a,g) or {"Pickup",g.x,g.y,g.z+.9}
                end
                a.label=a.van and "UNLOAD PARCEL" or s.spec.carry
                mark(a,a.receipt)
                log("next "..a.label)
            else
                guide(a)
                if a.receipt and (a.job.id=="dock" or a.job.id=="parcel") then
                    a.label="SIGN OFF"
                    log("manual sign-off / carton unavailable")
                end
            end
            log("handoff "..a.job.id.." "..a.step.." "..(a.receipt and a.receipt[1] or "self service"))
        end
        local function approach(h,other)
            call("TASK::TASK_TURN_PED_TO_FACE_ENTITY","h,h,i32->",h,other,650)
        end
        local function pose(h,id,duration)
            call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",h,id,duration,true,0,0,false)
        end
        local function freeHands(p)
            for _,side in ipairs({"LEFT","RIGHT"}) do
                local h=call("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_"..side.."_HAND","h->h",p)
                if not h or vise.native.handle_valid(h) then return false end
            end
            return true
        end
        function api.exchange(a)
            local s=a.siteWork
            local g=s and s.gear
            local p=env.ped()
            if a.fix then
                if not a.fix.time then
                    a.fix.time=0
                    if call("TASK::PED_HAS_USE_SCENARIO_TASK","h->b",p)==false and freeHands(p) then
                        pose(p,0xA1784D18,1300)
                    end
                    a.label="SERVICING"
                end
                return true
            end
            if a.lift then
                a.lift=nil;a.van=nil
                -- The former sorting scenario could leave its own prop in
                -- the right hand. Never remove or replace player equipment.
                if g and contact(a) and freeHands(p) and carry(g,p,"worker")
                    and (g.name~="prop_am_box_cardboard_01a" or bound(g)) then
                    a.carrying=p
                elseif a.job.id=="dock" or a.job.id=="parcel" then
                    guide(a)
                    if a.receipt then a.label="SIGN OFF" end
                    log("manual sign-off / no carton attached")
                    return true
                end
                guide(a)
                return true
            end
            if not a.receipt or not contact(a) then return false end
            local h=s.person.h
            s.person.move=nil
            call("PED::_TERMINATE_PED_SCENARIO_PROPS","h->",h)
            call("TASK::CLEAR_PED_TASKS_IMMEDIATELY","h,b,b->",h,false,false)
            approach(h,p)
            if call("TASK::PED_HAS_USE_SCENARIO_TASK","h->b",p)==false then approach(p,h) end
            a.exchange={age=0,p=p,h=h}
            clearRoute()
            a.label="SIGNING OFF"
            return true
        end
        local function fallback(a)
            api.pack(a)
            a.receipt=nil;a.label="CONFIRM AT MARKER"
            mark(a,a.dest)
            log("confirm at original marker")
        end
        local function updateExchange(a,dt,x,y,z)
            local s=a.siteWork
            local g=s and s.gear
            local e=a.exchange
            if a.fix then api.repair(a,dt,x,y,z);return end
            if a.lift then
                if a.van then
                    local b=rear(a)
                    if not b or not bound(g) or not contact(a) or (b[2]-a.receipt[2])^2+(b[3]-a.receipt[3])^2>1 then fallback(a) end
                elseif not g or object(g)~=g.h or not contact(a) then fallback(a) end
                return
            end
            if a.waitSave or not a.receipt then return end
            local t=contact(a)
            if not t then log("contact unavailable");fallback(a);return end
            for i=2,4 do a.receipt[i]=t[i] end
            if a.carrying and (not bound(g) or a.carrying~=env.ped() or env.vehicle()) then
                fallback(a);return
            end
            if not e then return end
            if e.p~=env.ped() or env.vehicle() or (x-t[2])^2+(y-t[3])^2>2.65^2 or math.abs(z-t[4])>1.6 then
                log("exchange interrupted by movement")
                fallback(a);return
            end
            -- A pivot or step off the curb can briefly clear the on-foot flag.
            -- Do not advance the exchange or pay while the actor is unsettled.
            if not env.standing(e.p) then
                e.unsteady=(e.unsteady or 0)+dt
                if e.unsteady>1 then log("exchange interrupted by stance");fallback(a) end
                return
            end
            e.unsteady=0
            e.age+=dt
            if not e.started and e.age>=.6 then
                e.started=true
                pose(e.h,0xA1784D18,2600)
                if call("TASK::PED_HAS_USE_SCENARIO_TASK","h->b",e.p)==false and (a.carrying or freeHands(e.p)) then
                    pose(e.p,0xD09D982D,1550)
                    e.acting=true
                end
            elseif not e.passed and e.age>=1.45 then
                e.passed=true
                log("present "..a.job.id.." acting="..tostring(call("PED::IS_PED_USING_SCENARIO_HASH","h,u32->b",e.p,0xD09D982D)))
                if a.carrying then
                    e.transfer=carry(g,e.h,"recipient")
                    a.carrying=nil
                end
            elseif e.age>=2.35 then
                log("exchange "..a.job.id.." "..a.step.." recipient="..tostring(call("PED::IS_PED_USING_SCENARIO_HASH","h,u32->b",e.h,0xA1784D18)).." held="..tostring(e.transfer and bound(g) or false))
                a.complete=true
            end
        end
        local motorAt,returnCar
        -- The host can retain spawned vans after release. Keep the exact
        -- handles, reuse one per model, and never remove a vehicle from traffic.
        local fleet={}
        local function assigned(p)
            return p and p.h and env.exists(p.h,p.hash) and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",p.h)==true
        end
        local function locate(p)
            check(assigned(p),"Vehicle left the area. Reopen Work.")
            local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",p.h,true)
            check(x and Nav.set_waypoint(x,y,z),"GPS unavailable")
            say("Company vehicle marked. Use Resume GPS to return to work.")
        end
        function api.fieldUpdate(a,dt)
            -- Object removal can finish on a later frame. Only follow up on
            -- the exact job prop if the engine has kept it at the worksite.
            for i=#packed,1,-1 do
                local p=packed[i]
                p.wait-=dt
                if p.wait<=0 then
                    local gone=not env.exists(p.h,p.hash)
                    if not gone and object(p)==p.h then
                        call("ENTITY::SET_OBJECT_AS_NO_LONGER_NEEDED","buf->",buffer.fromstring(p.h))
                    end
                    log("packed "..p.name.." gone="..tostring(gone))
                    table.remove(packed,i)
                end
            end
            for i=#late,1,-1 do
                local p=late[i]
                p.ttl-=dt
                if p.motor then p.h=motorAt(p) elseif p.gear then p.h=object(p) else p.h=env.findPed(p,1.4) end
                if p.h or p.ttl<=0 then
                    if p.motor then returnCar(p) else clearAsset(p) end
                    table.remove(late,i)
                end
            end
            if not a or not a.job then return end
            if a.job.legs then api.motorTick(a,dt) end
            local ok,x,y,z=Nav.player_coords()
            if not ok then return end
            local d=a.dest
            local dist=(x-d[2])^2+(y-d[3])^2
            if dist>55^2 or math.abs(z-d[4])>9 then
                if a.job.id=="garage" then api.releaseBay(a.loan);a.fix=nil end
                if a.siteWork then api.pack(a) end
                if a.receipt then a.receipt=nil;a.label="CONFIRM AT MARKER";mark(a,d) end
                return
            end
            if a.job.id=="garage" then
                api.watchBay(a)
                if dist<23^2 and not a.finished then api.serviceTick(a,dt) end
            end
            if a.finished then
                if a.siteWork and a.siteWork.person and a.siteWork.person.move and not a.exchange then lineTick(a,a.siteWork,dt) end
                if a.receipt then
                    a.remaining=math.ceil(math.sqrt((x-a.receipt[2])^2+(y-a.receipt[3])^2))
                end
                updateExchange(a,dt,x,y,z)
                return
            end
            if a.indoor and not inside(a.r.track,x,y,z) then return end
            if not a.siteWork and dist<31^2 and math.abs(z-d[4])<5 then
                local t=jobs[a.job.id]
                local origin={d[1],d[2],d[3],d[4]+((a.job.legs or a.indoor) and 0 or .94)}
                local s={age=0,spec=t,origin=origin,indoor=a.indoor,offset=a.job.legs and 0 or (a.step-1)*2}
                a.siteWork=s
                if t.counter then promote(a,s) end
                if not s.person then s.person=request(t.people[(a.step-1+a.r.n)%#t.people+1]) end
                s.gear=request(t.prop)
                if s.gear then s.gear.gear=true end
            end
            local s=a.siteWork
            if s then
                s.age+=dt
                materialize(s.person,a,s)
                materialize(s.gear,a,s)
                lineTick(a,s,dt)
            end
        end
        motorAt=function(p)
            if not p or not p.sent then return end
            local n,h=env.nearby(p.bay,2,3,p.hash)
            if n==1 and h and env.exists(h,p.hash) and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)==true then
                local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
                if x and (x-p.bay[1])^2+(y-p.bay[2])^2<1 and math.abs(z-p.bay[3])<2 then return h end
            end
        end
        returnCar=function(p)
            release(p)
            if not p then return end
            local h=p.h or motorAt(p)
            if p.confirmed and assigned(p) then
                fleet[p.name]=p
                log("parked "..p.name.." in fleet")
            elseif h and env.exists(h,p.hash) and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)==true then
                call("ENTITY::SET_VEHICLE_AS_NO_LONGER_NEEDED","buf->",buffer.fromstring(h))
            end
        end
        -- Resolve only an isolated, newly spawned mission actor. Never promote a bystander.
        function api.nightPerson(a,dt)
            local private=a.mode=="private"
            if not a.person then
                a.tries=(a.tries or 0)+1
                local pool={"s_m_x_aa_postalworker_00","s_m_x_aa_constructionworker_00","s_m_m_aa_bouncerhigh_00"}
                local name=private and pool[(a.tries-1)%#pool+1] or a.club.model
                local p=request(name)
                if not p then return false end
                a.person=p
                a.scene={age=0,person=p,origin=a.origin,indoor=private,booth=a.booth,offset=a.tries%8,
                    spec={scenario=private and 0x739EC644 or 0xA98783F1}}
            end
            local p,s=a.person,a.scene
            s.age+=dt
            if p.sent and not p.h and s.age>6.5 then error("Booking actor unavailable",0) end
            materialize(p,a,s)
            if p.h then
                check(ours(p),"Booking actor lost")
                return true
            end
            if not p.held then a.person=nil end
            return false
        end
        function api.endField(a)
            if a and a.night then api.leaveBooth(a);retireAsset(a.person);a.person=nil;return end
            if not a or not a.job then return end
            api.pack(a)
            local car=a.loan
            api.releaseBay(car)
            a.loan=nil
            if car and car.sent and not car.h then
                car.ttl=10;car.motor=true;table.insert(late,car)
            else returnCar(car) end
        end
        function api.flushField()
            for _,p in ipairs(late) do
                if p.motor then returnCar(p) else clearAsset(p) end
            end
            table.clear(late)
            for _,p in pairs(fleet) do
                if assigned(p) then call("ENTITY::SET_VEHICLE_AS_NO_LONGER_NEEDED","buf->",buffer.fromstring(p.h)) end
            end
            table.clear(fleet)
        end
        local function vacant(b,hash)
            env.bayCheck(b,hash)
            for _,offset in ipairs({{0,0},{0,2.3},{0,-2.3},{.95,0},{-.95,0}}) do
                local c,s=math.cos(b[4]),math.sin(b[4])
                local x=b[1]+offset[1]*c-offset[2]*s
                local y=b[2]+offset[1]*s+offset[2]*c
                local f=env.floor(x,y,b[3])
                check(f and math.abs(f-b[3])<.3 and env.nearby({x,y,f+.95},3,1.15)==0,"Need open, flat parking")
            end
        end
        -- Use the fleet's empty-bay checks and asynchronous model/handle
        -- verification. Never select a nearby ambient or owned car for service.
        local repairs={
            {"TEST ENGINE","Engine","ENGINE_HEALTH",0,2.85},
            {"ALIGN BODY","Body","BODY_HEALTH",-1.65,.3},
            {"DETAIL CAR","Finish","DIRT_LEVEL",1.65,-.6}
        }
        local function serviceable(p)
            if not assigned(p) or not p.customer or p.name~="intruder" or env.vehicle()==p.h
                or call("ENTITY::IS_ENTITY_DEAD","h->b",p.h)~=false
                or call("ENTITY::IS_ENTITY_ATTACHED","h->b",p.h)~=false
                or (call("ENTITY::GET_ENTITY_SPEED","h->f32",p.h) or 1)>.12
                or call("VEHICLE::GET_VEHICLE_NUMBER_OF_PASSENGERS","h->i32",p.h)~=0 then return false end
            for i=-1,2 do
                if call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",p.h,i)~=true then return false end
            end
            local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",p.h,true)
            return x and (x-p.bay[1])^2+(y-p.bay[2])^2<.6^2 and math.abs(z-p.bay[3])<1.6
        end
        local function reading(p,i)
            return call("VEHICLE::GET_VEHICLE_"..repairs[i][3],"h->f32",p.h)
        end
        local function setPart(p,i,n)
            if i==1 then return end
            call("VEHICLE::SET_VEHICLE_"..repairs[i][3],"h,f32->",p.h,n)
        end
        local function initialise(p)
            local e,b,d=reading(p,1),reading(p,2),reading(p,3)
            log("intake engine="..tostring(e).." body="..tostring(b).." dirt="..tostring(d))
            if not e or not b or not d then return end
            p.full=e>10 and 1000 or 1
            -- Only the newly issued empty shop vehicle receives starting wear.
            -- Never reapply wear on a later ticket or on a reused car.
            if p.fresh and p.age<=3 and e>=p.full*.98 and b>=p.full*.98
                and env.nearby(p.bay,1,3)==0 and motorAt(p)==p.h then
                -- Engine wear is nonlinear on this build. A .96 input settles at .80.
                if p.full==1 then call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH","h,f32->",p.h,.96) end
                setPart(p,2,p.full*.86)
                setPart(p,3,.85)
            end
            p.fresh=nil
            p.inspected=true
        end
        function api.releaseBay(p)
            if not p or not p.secured then return end
            if env.exists(p.h,p.hash) then call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",p.h,false) end
            p.secured=nil
            log("released service bay")
        end
        function api.watchBay(a)
            local p=a.loan
            if not p or not p.secured then return end
            if not serviceable(p) then
                api.releaseBay(p)
                a.shopClosed=true
            end
        end
        function api.serviceTick(a,dt)
            if not env.bayCheck or a.shopClosed or call("MISC::_IS_SAVE_IN_PROGRESS","->b")~=false then return end
            if not a.loan then
                if a.issued then return end
                local old=fleet.intruder
                if assigned(old) then
                    if not serviceable(old) then a.shopClosed=true;return end
                    a.loan=old;a.issued=true;fleet.intruder=nil
                    log("customer car reused")
                    return
                end
                a.search=(a.search or 0)-dt
                if a.search>0 then return end
                a.search=2
                local hash=string.lower(env.model("intruder"))
                for _,xy in ipairs({{-1421,2508},{-1429,2513},{-1414,2507},{-1430,2507},{-1426,2505},{-1415,2527},{-1418,2531},{-1436,2523},{-1406,2519}}) do
                    local z=env.floor(xy[1],xy[2],13.5)
                    if not z or call("PATH::IS_POINT_ON_ROAD","v3->b",xy[1],xy[2],z+.15)~=false then continue end
                    local bay={xy[1],xy[2],z,0}
                    if not pcall(vacant,bay,hash) then continue end
                    local p=request("intruder")
                    if not p then a.shopClosed=true;return end
                    p.bay=bay;p.age=0;p.customer=true;p.fresh=true
                    a.loan=p
                    log("service bay "..xy[1].." "..xy[2])
                    return
                end
                return
            end
            local p=a.loan
            if not p.h then api.motorTick(a,dt);return end
            if p.inspected and not p.secured and serviceable(p) then
                call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",p.h,true)
                p.secured=true
            end
            if not p.inspected then
                p.age+=dt
                if p.age>=.8 and serviceable(p) then initialise(p) end
                if p.age>4 then p.fresh=nil;a.shopClosed=true end
            end
        end
        function api.workOrder(a)
            local p=a.loan
            if a.shopClosed or not p or not p.inspected or not p.secured or not serviceable(p) then log("bay unavailable / paper order, intake="..tostring(p and p.inspected));return false end
            local part=repairs[a.step]
            local x,y,z=call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",p.h,part[4],part[5],0)
            if not x then return false end
            local f=env.floor(x,y,z)
            if not f or math.abs(f-z)>1.5 then log("part inaccessible");return false end
            a.fix={car=p,part=a.step}
            a.receipt={part[2],x,y,f+.94};a.label=part[1]
            mark(a,a.receipt)
            log("repair order "..part[2])
            return true
        end
        -- Credit each completed service once. Keep it on the shift until
        -- the final signature so cancellations never leave partial credits.
        local function serviceCredit(a,w,after)
            local i=w.part
            for _,v in ipairs({w.before or false,after or false,w.goal or false}) do
                if type(v)~="number" or not (v>=0 and v<math.huge) then return false end
            end
            if i~=a.step or (i~=1 and i~=2 and i~=3) then return false end
            local clean=i==3
            if clean and after>.02 or not clean and (w.goal<=0 or after<w.goal*.99) then return false end
            local improved=clean and w.before>.02 or not clean and w.before<w.goal*.99
            a.serviceParts=a.serviceParts or {}
            if not a.serviceParts[i] then
                a.serviceParts[i]=improved and 12 or 8
                a.servicePay=(a.servicePay or 0)+a.serviceParts[i]
            end
            return true
        end
        function api.repair(a,dt,x,y,z)
            local w=a.fix
            local p=w.car
            local i=w.part
            if a.shopClosed or not p.secured or not serviceable(p) or a.loan~=p or a.step~=i then
                a.fix=nil;log("service aborted / bay occupied or car moved");guide(a);return
            end
            if not w.time or call("MISC::_IS_SAVE_IN_PROGRESS","->b")~=false then return end
            local t=a.receipt
            if not env.standing(env.ped()) or (x-t[2])^2+(y-t[3])^2>2.2^2 or math.abs(z-t[4])>1.8 then
                w.time=nil;a.label=repairs[i][1];return
            end
            w.time+=dt
            if w.time<1.35 then return end
            if not w.result then
                w.before=reading(p,i)
                if not w.before then a.fix=nil;guide(a);return end
                w.goal=i==3 and 0 or p.full
                if i==1 and w.before<w.goal then call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH","h,f32->",p.h,w.goal) elseif i==3 or w.before<w.goal then setPart(p,i,w.goal) end
                w.result=true
                return
            end
            local after=reading(p,i)
            local ok=serviceCredit(a,w,after)
            log("repair "..repairs[i][2].." before="..tostring(w.before).." after="..tostring(after).." verified="..tostring(ok))
            a.fix=nil
            if not ok then say("Service unconfirmed. Sign the work order at the shop.") end
            guide(a)
        end
        function api.motorTick(a,dt)
            local p=a.loan
            if not p or p.h then return end
            p.age+=dt
            if p.sent then
                p.h=motorAt(p)
                if p.h then
                    release(p)
                    p.confirmed=true
                    if not p.customer then say("Company "..jobs[a.job.id].label.." ready at your spot") end
                    log("loan "..p.name.." verified")
                    return
                end
            elseif p.age<=9 and call("STREAMING::HAS_MODEL_LOADED","u64->b",p.hash) then
                local b=p.bay
                local ok,msg=pcall(vacant,b,p.hash)
                if ok and call("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",p.hash,b[1],b[2],b[3]+.5,b[4])==1 then
                    p.sent=true;p.age=0;a.issued=true;return
                end
                release(p);a.loan=nil;say(ok and "Delivery declined" or tostring(msg));return
            end
            if p.age>9 then
                if p.sent then p.ttl=12;p.motor=true;table.insert(late,p) else release(p) end
                a.loan=nil;say("Delivery unconfirmed. Continue in your own vehicle.")
            end
        end
        function api.vehiclePage(a)
            local t=jobs[a.job.id]
            local function guard()
                check(a==active and not panel and not a.issued and not a.loan,"Check your active shift")
                valid(a.r)
                check(controlled() and env.standing(env.ped()),"Stand on foot in free roam")
            end
            if a.issued or a.loan then
                local p=a.loan
                page({{"Locate "..t.label,assigned(p) and function()
                    check(active==a and a.loan==p,"Shift changed")
                    locate(p)
                end or nil,"Use Resume GPS for the next stop"},
                {"Back",function() end,"One company vehicle per shift"}},t.label.." / Assigned")
                return
            end
            local pool=fleet[t.vehicle]
            if assigned(pool) then
                page({{"Reuse "..t.label,function()
                    guard()
                    check(fleet[t.vehicle]==pool and assigned(pool),"Reopen Company vehicle")
                    check(call("ENTITY::IS_ENTITY_DEAD","h->b",pool.h)==false,"Vehicle out of service")
                    check(call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",pool.h,-1)==true,"Company vehicle in use")
                    locate(pool)
                    fleet[t.vehicle]=nil
                    a.loan=pool;a.issued=true
                    log("reused "..t.vehicle)
                end,"GPS to the last parking spot"},
                {"Back",function() end,"Or take your own ride"}},t.label.." / Fleet")
                return
            end
            fleet[t.vehicle]=nil
            page({{"Mark parking spot",function()
                guard()
                local ok,x,y,z=Nav.player_coords()
                local yaw=call("ENTITY::GET_ENTITY_HEADING","h->f32",env.ped())
                local f=ok and env.floor(x,y,z)
                check(f and yaw and math.abs(z-f)<1.45 and call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",env.ped())==0,"Stand outdoors on pavement")
                a.bay={x,y,f,yaw}
                say("Spot marked. Step 6-40 m away and request your "..t.label)
            end,"Stand in an empty outdoor space"},
            {"Request "..t.label,function()
                guard()
                check(a.bay,"Mark your parking spot first")
                local hash=string.lower(env.model(t.vehicle))
                vacant(a.bay,hash)
                check(call("STREAMING::IS_MODEL_A_VEHICLE","u64->b",hash),"Unavailable vehicle")
                local p=request(t.vehicle)
                check(p,"Vehicle unavailable")
                p.bay=a.bay;p.age=0;a.loan=p
                say("Company vehicle requested. Stay nearby.")
            end,"On foot, 6-40 m from your spot"},
            {"Terms",nil,"Free loan / Reuse next shift if available"},
            {"Back",function() end}},"Fleet / "..t.label)
        end
    end
    local function stop()
        dismiss()
        if not (active and active.payout) then
            api.endField(active)
            if active and active.ryde then api.releaseRide(active,false) end
        end
        if flow:is_running() then flow:abort("Shift ended") end
        clearRoute()
        active=nil
    end
    api.stop=stop
    flow:state("localjob",{on_enter=routeTo,on_exit=clearRoute})
    local function station(a)
        local job=a.job
        local d=job.legs[a.step]
        a.dest=d
        a.label=job.task.." "..a.step.."/3"
        a.zone=Nav.ZoneWatch.new(d[2],d[3],d[4],job.radius,job.radius+.65,{use_2d=true,max_dz=2})
    end
    local function travel(m)
        local a=active
        dismiss()
        api.pack(a,true)
        a.finished=nil;a.receipt=nil
        a.bonus=m.bonus
        a.step+=1
        if not a.job.legs then
            clearRoute()
            a.label="START TICKET "..a.step.."/3"
            if a.job.id=="dock" then
                -- Local blip only. Leave the player's GPS free between tickets.
                local d=a.dest
                local b=tracker:add_coord_blip(d[2],d[3],d[4])
                vise.log("TC Work | dispatch marker="..tostring(b))
            end
            vise.log("TC Work | next "..a.label)
            return
        end
        station(a)
        local ok,msg=pcall(routeTo)
        if not ok then stop();error(msg,0) end
        vise.log("TC Work | "..a.job.id.." stop "..(a.step-1).." done bonus="..a.bonus)
    end
    -- Ticket-specific follow-ups use the same controls and measurements as the base job.
    local tasks={
        deli={"Catering add-on","portions","Pack sides","Soup","Fruit","Chips","Seal trays"},
        dock={"Stock recount","cases","Load onward","Cold","Bulk","Express","Scan pallets"},
        survey={"Grade check","cm","Set marker","North","East","West","Set anchors"},
        bar={"Private party","oz","Add garnish","Mint","Lime","Orange","Pour pair"},
        garage={"Pressure test","psi","Fetch tool","Jack","Gauge","Socket","Test brakes"},
        parcel={"Extra pickup","boxes","Sort label","Red","Blue","Green","Scan labels"},
        road={"Lane closure","cones","Mark lane","Left","Middle","Right","Place cones"},
        line={"Backup supply","amps","Test circuit","Feed","Meter","Fuse","Check fuses"}
    }
    local function shiftEvent(a)
        local hour=env.native("CLOCK::GET_CLOCK_HOURS","->i32")
        if type(hour)~="number" or hour<0 or hour>23 then return end
        local seed=a.r.n+a.job.tip+math.floor(hour/3)
        local busy=(a.job.id=="deli" and hour>=11 and hour<=14)
            or (a.job.id=="bar" and (hour>=18 or hour<=2))
        local k=(seed+(busy and 1 or 0))%5
        local spec=tasks[a.job.id]
        local target=2+(math.floor(hour/2)+3*a.r.n+a.job.tip)%7
        local title=({"Rush order","Quality check",spec[1],spec[3],spec[7]})[k+1]
        a.event={title=title,kind=k,rush=k==0,step=1+seed%3,value=({6,8,8,9,10})[k+1],spec=spec,target=target}
        vise.log("TC Work | event "..a.job.id.." "..title.." ticket="..a.event.step)
    end
    local function followup(m)
        local e=m.event
        local spec=e.spec
        m.inspect=true;m.dial=false;m.adjusting=false
        m.phase=0;m.cursor=0;m.delay=.35;m.flash=0
        m.ticket={e.title,{}}
        if e.kind==2 then
            m.adjusting=true;m.ticket.unit=spec[2];m.ticket.meter=e.target;m.level=0
        elseif e.kind==3 then
            m.options={spec[4],spec[5],spec[6]}
            local i=1+e.target%3
            local j=1+(i+e.target%2)%3
            m.ticket[2]={i,j};m.pick=1;m.part=1
            m.ticket[1]=e.title.." / "..m.options[i].." + "..m.options[j]
        else
            m.dial=true;m.width=.10;m.center=e.kind==4 and .32 or .58
            m.ticket[3]=e.kind==4 and "Check 1/2" or "Inspect"
        end
    end
    local function clockIn(job,r)
        check(not active and not panel,"Finish your current shift")
        valid(r)
        local d=job.site
        active={job=job,r=r,step=1,route={job.name,job.pay,1},label="CLOCK IN / "..string.upper(job.name),
            dest=d,indoor=job.inside~=nil,wage=job.pay,elapsed=0,
            zone=Nav.ZoneWatch.new(d[2],d[3],d[4],job.radius,job.radius+.65,{use_2d=true,max_dz=2})}
        shiftEvent(active)
        if job.legs then station(active) end
        if not flow:start("localjob") or not flow:is_running() then
            stop();error("Cannot start shift. Check GPS.",0)
        end
    end
    local function listings(id)
        local list={}
        for _,base in ipairs(shifts) do
            local r=history(id,base)
            local job=table.clone(base)
            if r then
                local grade,raise,nextGrade=tier(r.n)
                job.grade=grade;job.pay+=raise
                local function preview()
                    local info={{"Route to work",function() clockIn(job,r) end,job.site[1]},
                        {"Three tickets",nil,job.hint},
                        {"Shift pay",nil,env.cash(job.pay).." + "..env.cash(job.tip).." per clean ticket"},
                        {grade.." / "..nextGrade,nil,r.n.." shifts / "..r.perfect.." perfect / "..env.cash(r.total)},
                        {"Back",function() end}}
                    if job.id=="garage" then table.insert(info,4,{"Bay work / up to $36",nil,"$8 per check + $4 per repair"}) end
                    page(info,job.name)
                end
                table.insert(list,{job.name,preview,job.site[1].." / "..env.cash(job.pay).." + bonus"})
            else
                table.insert(list,{job.name,nil,"Payment needs review"})
            end
        end
        table.insert(list,{"Back",function() end})
        page(list,"Local shifts")
    end
    -- Leave pre-existing attachments and ambient activities alone.
    local function handsFree(p)
        for _,side in ipairs({"LEFT","RIGHT"}) do
            local h=env.native("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_"..side.."_HAND","h->h",p)
            if not h or vise.native.handle_valid(h) then return false end
        end
        return true
    end
    -- The companion hotel script treats any scenario as sitting. Renew
    -- its existing short exclusion while working. It expires on reload.
    local function guardPrompt(m)
        vise.events.emit("trashcat:using_furniture",true)
        m.renew=m.t+.4
    end
    local function openTicket(a)
        local p=env.ped()
        local j=a.job
        valid(a.r)
        clearRoute()
        local m={game=true,job=j,title=j.name,where=a.dest,id=a.r.id,ped=p,held=true,t=0,round=1,
            bonus=0,delay=0,flash=0,seed=j.ordered and 0 or a.r.n%#j.tickets}
        m.round=a.step;m.bonus=a.bonus or 0
        panel=m
        a.onSite=true
        nextTicket(m)
        if a.event and a.step==a.event.step then
            m.event=a.event
            m.ticket=table.clone(m.ticket)
        end
        guardPrompt(m)
        if env.native("TASK::PED_HAS_USE_SCENARIO_TASK","h->b",p)==false and handsFree(p) then
            env.native("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",p,j.anim,90000,true,0,0,false)
            m.requested=true
        end
    end
    local function payTicket(m)
        local shift=active
        -- Wait only before the first bank attempt. A result that is already
        -- ambiguous must stay in the normal pending-record recovery path.
        if env.native("MISC::_IS_SAVE_IN_PROGRESS","->b")==true then
            if not shift.waitSave then
                shift.waitSave=0
                shift.label="PAY AFTER SAVE"
                say("Shift complete / saving, please wait")
                vise.log("TC Work | holding final ticket during save")
            end
            return
        end
        shift.waitSave=nil
        local r=active.r
        local j=m.job
        local extra=active.extra or 0
        local service=active.servicePay or 0
        local amount=j.pay+m.bonus+extra+service
        local perfect=m.bonus==3*j.tip
        -- Retire the ticket before touching the wallet. Even an ambiguous
        -- BuckMe result cannot reenter payout on another controller edge.
        dismiss()
        api.endField(active)
        active=nil
        flow:complete(amount)
        env.refresh()
        valid(r)
        check(Bank.valid(r.total+amount),"Work record full")
        Bank.settle(table.concat({"s1",r.n+1,r.total+amount,r.perfect+(perfect and 1 or 0)},","),amount,r.key,r.raw,j.name,shift)
        env.refresh()
        local result=perfect and "Perfect shift" or j.name
        if j.grade then
            local newGrade=tier(r.n+1)
            if newGrade~=j.grade then result=j.name.." / Promoted to "..newGrade end
        end
        say(result.." / BuckMe +"..env.cash(amount)..". Save your game.")
        vise.log("TC Work | paid "..j.id.." "..amount.." bonus="..m.bonus.." event="..extra.." service="..service)
    end
    function api.shiftInput(m,action,dt,paused)
        if paused or action==1 or (m.t>90 and not m.inspect) or not active or env.ped()~=m.ped or not atStop(m.where,m.id) then
            stop();say("Clocked out. No payment.");return
        end
        if m.inspect and m.t>90 then api.receipt(active,m);return end
        if m.t>=m.renew then guardPrompt(m) end
        if m.requested and not m.checked and m.t>=1.5 then
            m.checked=true
            m.playing=env.native("PED::IS_PED_USING_SCENARIO_HASH","h,u32->b",m.ped,m.job.anim)==true
            vise.log("TC Work | scenario "..m.job.id.." active="..tostring(m.playing))
        end
        m.flash=math.max(0,m.flash-dt)
        if m.delay>0 then m.delay-=dt;return end
        if m.adjusting then
            if action==5 or action==6 then
                m.level=math.clamp(m.level+(action==5 and -1 or 1),0,10)
            end
        elseif m.dial then
            -- Evaluate the button against the marker the player actually saw.
            if action~=4 then
                m.phase=(m.phase+dt*(.60+.06*m.round))%2
                m.cursor=1-math.abs(1-m.phase)
            end
        elseif action==2 or action==3 then
            m.pick=(m.pick-1+(action==2 and -1 or 1))%#m.options+1
        end
        if action~=4 then return end
        local seq=m.ticket[2]
        local hit
        if m.adjusting then hit=m.level==m.ticket.meter
        elseif m.dial then hit=math.abs(m.cursor-m.center)<=m.width
        else hit=m.pick==seq[m.part] end
        if m.inspect then
            if hit and not m.second and (m.event.kind==3 or m.event.kind==4) then
                m.second=true;m.delay=.25
                if m.dial then m.ticket[3]="Check 2/2";m.center=.72
                else m.part=2;m.pick=1 end
                return
            end
            if hit then active.extra=m.event.value end
            vise.log("TC Work | inspection hit="..tostring(hit))
            api.receipt(active,m);return
        end
        if not hit then
            m.clean=false;m.delay=.32;m.flash=1.35;m.feedback="Retry   /   Bonus lost for this step"
            return
        end
        m.delay=.16;m.flash=.65;m.feedback="Good"
        if m.adjusting then
            m.adjusting=false
            if m.ticket[3] then m.dial=true;return end
        elseif not m.dial then
            m.part+=1
            if m.part<=#seq then
                if m.ticket.sets then m.options=m.ticket.sets[m.part];m.pick=1 end
                return
            end
            if m.ticket.meter then m.adjusting=true;return end
            if m.ticket[3] then m.dial=true;return end
        end
        if m.clean then m.bonus+=m.job.tip end
        if m.event and m.clean then
            if m.event.rush then
                if m.t<=20 then active.extra=m.event.value end
                vise.log("TC Work | rush earned="..tostring(active.extra or 0))
            elseif m.t<80 then
                followup(m)
                return
            end
        end
        api.receipt(active,m)
    end
    function api.drawShift(ui,m)
        if m.dance then api.drawDance(ui,m);return end
        local sw,sh=ui.viewport_size()
        local x,y=math.floor(sw*.045),math.max(8,math.min(math.floor(sh*.18),sh-290))
        local function box(l,t,w,h,r,g,b,alpha,rad) ui.draw_rect(x+l,y+t,w,h,r,g,b,alpha or 1,rad or 0) end
        local function line(l,t,s,r,g,b) ui.draw_text(x+l,y+t,s,r or .96,g or .97,b or .96,1) end
        box(0,0,360,281,.035,.065,.079,.96,10)
        box(16,15,4,17,1,.7,.36,1,2)
        line(28,15,"DAYBOOK   /   "..string.upper(m.title),1,.83,.57)
        line(302,15,math.ceil(90-m.t).."s",.87,.91,.91)
        for i=1,3 do
            local c=i<m.round and {.46,.9,.78} or i==m.round and {1,.7,.36} or {.22,.3,.31}
            box(16+(i-1)*111,43,106,4,c[1],c[2],c[3],1,2)
        end
        line(16,59,(m.job.legs and "STOP  0" or "TICKET  0")..m.round.."  /  03",.66,.78,.81)
        line(207,59,env.cash(m.job.pay).."   +   "..env.cash(m.bonus+(active.servicePay or 0)+(active.extra or 0)).." bonus",.55,.93,.79)
        line(16,82,m.ticket[1])
        if m.adjusting then
            local unit=m.ticket.unit
            line(16,117,"Target  "..m.ticket.meter.." "..unit,.55,.93,.79)
            line(207,117,"Set  "..m.level.." "..unit,1,.83,.57)
            for i=0,10 do
                local l=17+i*30
                box(l,158,24,17,.19,.27,.29,1,3)
                if i==m.ticket.meter then box(l,158,24,17,.18,.79,.58,1,3) end
                if i==m.level then box(l,182,24,5,1,.83,.57,1,2) end
            end
        elseif m.dial then
            line(16,121,m.ticket[3].."   /   Press in the green zone",.78,.86,.88)
            box(16,160,328,16,.19,.27,.29,1,4)
            box(16+328*(m.center-m.width),160,656*m.width,16,.18,.79,.58,1,3)
            box(14+328*m.cursor,153,4,30,1,.96,.85,1,2)
        else
            for i,choice in ipairs(m.options) do
                local top=109+32*(i-1)
                if i==m.pick then
                    box(12,top,336,29,.62,.91,.82,1,4)
                    line(23,top+6,choice,.04,.12,.11)
                    line(290,top+6,m.part.." / "..#m.ticket[2],.04,.12,.11)
                else line(23,top+6,choice,.85,.9,.92) end
            end
        end
        local event=m.event and m.clean and (m.inspect and "One try   /   +"..env.cash(m.event.value).."   /   Base pay safe"
            or m.event.rush and ("Rush   +"..env.cash(m.event.value).."   /   "..math.max(0,math.ceil(20-m.t)).."s to finish clean")
            or m.event.title.." / Clean for +"..env.cash(m.event.value))
        line(16,214,event or m.flash>0 and m.feedback or (m.adjusting and "Match the target reading" or m.dial and "Wait for the marker" or m.ticket.sets and (m.part==1 and "Find the parcel" or "Confirm the handoff") or m.job.hint),1,.82,.56)
        box(16,240,328,1,.22,.3,.31)
        line(16,251,m.adjusting and "Left/Right     A / Enter   Set" or (m.dial and "" or "Up/Down    ").."A / Enter   "..(m.dial and m.ticket[3] or m.job.verb),.8,.9,.89)
        line(266,251,"B   Quit",.8,.9,.89)
    end

    -- RydeMe shares Daybook's one active job, route tracker and wallet.
    -- Driver stops and pedestrian waiting points are deliberately separate.
    local stops={
        {"Xero Belville",-1421,2508,13.45,-1421,2515,13.76,"Leonard"},
        {"Vivi's Deli",-1322,2879,10.32,-1322,2886,10.44,"Leonard"},
        {"Paper Boys",-1001,2915,10.05,-1001,2919,10.06,"Leonard"},
        {"Belville West",-1421.1,2841,9.34,-1421.1,2846.5,9.39,"Leonard"},
        {"Belville East",-1105.3,2837.96,9.62,-1108.05,2833.2,9.62,"Leonard"},
        {"Ambrosia",-2793.56,4154,22.68,-2788.8,4156.75,22.76,"Leonard"},
        {"North Beach",1414,2617.6,2.02,1414,2623.1,2.08,"Leonard"},
        {"Decor North",-357.8,2180.6,2.11,-352.3,2180.6,2.14,"Leonard"},
        {"Grayson",-5471.2,6838.15,15.3,-5468.45,6833.39,15.53,"Lummox"},
        {"Mount Kalaga",-4171.8,7134.54,64.63,-4169.05,7139.3,64.63,"Lummox"},
        {"Port Gellhorn",-6571.56,3584.1,3.71,-6576.33,3581.35,3.88,"Kelly"},
        {"Capri",-6498.9,479.5,7.16,-6498.9,485,7.2,"Kelly"},
        {"Watson Bay",-4397.36,-1948.3,17.84,-4402.12,-1951.05,17.99,"Mariana"},
        {"Hamlet North",-2407.6,-2685.5,8.23,-2413.1,-2685.5,8.11,"Mariana"},
        {"Hamlet South",-2681.8,-3496.8,6.91,-2681.8,-3504.3,6.89,"Mariana"},
        {"Watson West",-5115.44,-3315.8,3.2,-5120.2,-3318.55,3.17,"Mariana"},
        {"Permit Keys",-6358.34,-6396,1.69,-6363.1,-6398.75,1.72,"Mariana"},
        {"Shoeless Keys",-1964.24,-5369.9,4.55,-1969,-5372.65,4.52,"Mariana"},
        {"Key Lento",-3005.1,-6519.4,4.29,-3005.1,-6524.9,4.12,"Mariana"},
        {"VC Airport",-2291.6,-774.2,9.1,-2297.1,-774.2,9.21,"Vice-Dale"},
        {"Downtown",-678.4,198.1,2.48,-683.9,198.1,2.58,"Vice-Dale"},
        {"Tequesta",-1034.2,-864.9,2.65,-1039.7,-864.9,2.58,"Vice-Dale"},
        {"Peacock Bay",-1228.3,-1634.1,3.09,-1219.3,-1634.1,2.95,"Vice-Dale"},
        {"Southside",-1494.7,-2222.3,3.2,-1494.7,-2216.8,3.2,"Vice-Dale"},
        {"Balsero",-2266.4,905.9,6.18,-2266.4,900.4,6.26,"Vice-Dale"},
        {"Salton",-2100.2,376.6,1.93,-2100.2,382.1,1.98,"Vice-Dale"},
        {"Decor District",-89.94,2027.3,2.07,-96.43,2023.55,2.07,"Vice-Dale"},
        {"Stockyard",-323.3,1890.56,2.42,-320.55,1885.8,2.5,"Vice-Dale"},
        {"Bayside",-463.6,1629.9,2.01,-469.1,1629.9,1.97,"Vice-Dale"},
        {"Crosstown",-330.1,1002.06,1.31,-327.35,997.3,1.27,"Vice-Dale"},
        {"La Perle",-651,1327.5,1.47,-656.5,1327.5,1.43,"Vice-Dale"},
        {"Washington Is.",1548.4,2284.96,2.32,1545.65,2280.2,2.36,"Vice-Dale"},
        {"Washington Bch",1554.54,2463.5,1.87,1559.3,2466.25,1.93,"Vice-Dale"},
        {"Vice Beach",1873.34,1279.9,2.8,1879.83,1276.15,3.12,"Vice-Dale"},
        {"Oldby Island",1449,1517.76,4.45,1451.75,1513,4.41,"Vice-Dale"},
        {"Penmarch Isle",1069.04,2067.8,1.45,1073.8,2070.55,1.56,"Vice-Dale"},
        {"Port Vice City",290.84,-396.6,3.92,295.6,-393.85,3.87,"Vice-Dale"},
        {"Ocean Beach",1718.74,400.2,2.51,1723.5,402.95,2.53,"Vice-Dale"},
        {"Rockridge",-1553.5,1166.94,2.26,-1550.75,1171.7,2.16,"Vice-Dale"},
        {"Little Cuba",-1173.5,180.4,0.45,-1173.5,185.9,0.6,"Vice-Dale"},
        {"Casanova Is.",914.2,1376.7,1.58,914.2,1382.2,1.68,"Vice-Dale"},
        {"Vespucci Is.",546.3,1264.04,0.88,543.55,1268.8,0.91,"Vice-Dale"},
        {"Waxman Island",411.6,233.86,2.02,414.35,238.63,1.96,"Vice-Dale"},
        {"Catalan Island",251.1,1185,2.5,251.1,1190.5,2.55,"Vice-Dale"},
        {"Gloriana Key",466.2,-2027.7,3.69,466.2,-2033.2,3.64,"Vice-Dale"},
        {"Draper Island",-6755.14,4053.71,3.59,-6752.39,4048.95,3.34,"Kelly"},
        {"Buckskin Swamp",-3559.64,795.37,2.84,-3559.64,800.87,2.82,"Kelly"},
        {"Atlantic Is.",959.63,2921.26,5.44,954.87,2918.51,5.44,"Leonard"},
        {"Grayson West",-5778.43,6617.32,13.69,-5772.93,6617.32,13.72,"Lummox"},
        {"Bunch Farms",-4004.58,5742.78,90.33,-4004.58,5737.28,90.14,"Lummox"},
        {"North Impound",-2531.49,7900.47,23.57,-2534.24,7905.23,23.58,"Lummox"},
        {"Millport",-1334.26,6377.84,37.9,-1329.5,6375.09,37.89,"Lummox"},
        {"Trotman's",-1089.5,6469.05,29.48,-1092.25,6473.81,29.47,"Lummox"},
        {"Kalaga Market",-4042.48,7136.55,64.61,-4042.48,7142.05,64.61,"Lummox"},
        {"Waning Sands",137.17,4040.69,3.17,142.67,4040.69,3.38,"Leonard"},
        {"Sands Market",-257.69,4275.85,3.59,-262.45,4273.1,3.7,"Leonard"},
        {"Sands North",-619.04,4883.97,24.46,-619.04,4878.47,24.41,"Leonard"},
        {"Emerald Store",-3974.15,2123.73,5.32,-3979.65,2123.73,5.21,"Kelly"},
        {"Bargain World",-6366.39,2808.47,9.2,-6366.39,2802.97,9.14,"Kelly"},
        {"Citrus Farms",-3724.21,2931.46,27.63,-3728.97,2934.21,27.47,"Kelly"},
        {"Lola's Cantina",-3205.31,4281.89,26.79,-3202.56,4277.12,26.84,"Kelly"},
        {"Draper South",-6608.14,3914.56,6.84,-6603.38,3911.81,6.88,"Kelly"}
    }
    -- Map transport and shop anchors, thinned within each county.
    -- Pick the nearest service area once, never reclassify mid-shift.
    local countyPoints={
        {-1421,2508,"Leonard"},
        {-1322,2879,"Leonard"},
        {-1001,2915,"Leonard"},
        {-2794,4154,"Leonard"},
        {1414,2618,"Leonard"},
        {-358,2181,"Leonard"},
        {-5471,6838,"Lummox"},
        {-4172,7135,"Lummox"},
        {-6572,3584,"Kelly"},
        {-6499,480,"Kelly"},
        {-4397,-1948,"Mariana"},
        {-2408,-2685,"Mariana"},
        {-2682,-3497,"Mariana"},
        {-5115,-3316,"Mariana"},
        {-6358,-6396,"Mariana"},
        {-1964,-5370,"Mariana"},
        {-3005,-6519,"Mariana"},
        {-2292,-774,"Vice-Dale"},
        {-678,198,"Vice-Dale"},
        {-1034,-865,"Vice-Dale"},
        {-1228,-1634,"Vice-Dale"},
        {-1495,-2222,"Vice-Dale"},
        {-2266,906,"Vice-Dale"},
        {-2100,377,"Vice-Dale"},
        {-90,2027,"Vice-Dale"},
        {-464,1630,"Vice-Dale"},
        {-330,1002,"Vice-Dale"},
        {-651,1328,"Vice-Dale"},
        {1548,2285,"Vice-Dale"},
        {1873,1280,"Vice-Dale"},
        {1449,1518,"Vice-Dale"},
        {1069,2068,"Vice-Dale"},
        {291,-397,"Vice-Dale"},
        {1719,400,"Vice-Dale"},
        {-1553,1167,"Vice-Dale"},
        {-1173,180,"Vice-Dale"},
        {914,1377,"Vice-Dale"},
        {546,1264,"Vice-Dale"},
        {412,234,"Vice-Dale"},
        {466,-2028,"Vice-Dale"},
        {-6755,4054,"Kelly"},
        {-3560,795,"Kelly"},
        {960,2921,"Leonard"},
        {-5778,6617,"Lummox"},
        {-4005,5743,"Lummox"},
        {-2531,7900,"Lummox"},
        {-1334,6378,"Lummox"},
        {137,4041,"Leonard"},
        {-258,4276,"Leonard"},
        {-619,4884,"Leonard"},
        {-3974,2124,"Kelly"},
        {-6366,2808,"Kelly"},
        {-3724,2931,"Kelly"},
        {-3205,4282,"Kelly"},
        {-574,577,"Vice-Dale"},
        {-764,-183,"Vice-Dale"},
        {-394,-55,"Vice-Dale"},
        {-465,-482,"Vice-Dale"},
        {-617,-816,"Vice-Dale"},
        {-842,-1124,"Vice-Dale"},
        {-780,-1501,"Vice-Dale"},
        {-1193,-2013,"Vice-Dale"},
        {-1585,433,"Vice-Dale"},
        {-2715,823,"Vice-Dale"},
        {-764,883,"Vice-Dale"},
        {1880,1888,"Vice-Dale"},
        {1759,879,"Vice-Dale"},
        {1546,-33,"Vice-Dale"},
        {1898,-105,"Vice-Dale"},
        {-1034,1597,"Vice-Dale"},
        {-738,1818,"Vice-Dale"},
        {-1061,1253,"Vice-Dale"},
        {-1209,964,"Vice-Dale"},
        {-1243,562,"Vice-Dale"},
        {-1750,16,"Vice-Dale"},
        {-1496,-378,"Vice-Dale"},
        {-1191,-202,"Vice-Dale"},
        {-1215,-566,"Vice-Dale"},
        {-1661,-988,"Vice-Dale"},
        {-1755,-1778,"Vice-Dale"},
        {-1866,-2090,"Vice-Dale"},
        {712,41,"Vice-Dale"},
        {227,1158,"Vice-Dale"},
        {-33,-1728,"Vice-Dale"},
        {-214,-2020,"Vice-Dale"},
        {-2624,-2942,"Mariana"},
        {-2288,-3294,"Mariana"},
        {-448,3906,"Leonard"},
        {-7308,4861,"Kelly"},
        {-2267,3742,"Leonard"},
        {-750,6196,"Leonard"},
        {-1177,-1198,"Vice-Dale"},
        {-3163,6957,"Lummox"},
        {-2578,1372,"Vice-Dale"},
        {-2018,2820,"Leonard"},
        {-5569,-1451,"Mariana"},
        {-1793,-2463,"Vice-Dale"},
        {-6761,-96,"Kelly"},
        {1390,364,"Vice-Dale"},
        {-6936,283,"Kelly"},
        {-6329,3282,"Kelly"},
        {-3958,4687,"Kelly"},
        {-186,-1215,"Vice-Dale"},
        {-207,423,"Vice-Dale"},
        {-2271,-5270,"Mariana"},
        {-3316,-6595,"Mariana"},
        {-3346,5343,"Lummox"},
        {-2596,-3886,"Mariana"},
        {1992,1585,"Vice-Dale"},
        {2074,970,"Vice-Dale"},
        {1793,-483,"Vice-Dale"},
        {-2705,-6134,"Mariana"},
        {-2032,1146,"Vice-Dale"},
        {-5280,3586,"Kelly"},
        {-3380,2821,"Kelly"},
        {-5313,1088,"Kelly"},
        {-4486,221,"Kelly"},
        {-4098,-2360,"Mariana"},
        {-6231,-790,"Mariana"},
        {-3282,-2954,"Mariana"},
        {-4098,2808,"Kelly"},
        {-3881,707,"Kelly"},
        {-6372,3877,"Kelly"},
        {-3087,4309,"Leonard"},
        {-6192,4523,"Kelly"},
        {-825,-558,"Vice-Dale"},
        {-2787,4566,"Leonard"},
        {-4774,4441,"Kelly"},
        {-4764,2488,"Kelly"},
        {2134,411,"Vice-Dale"},
        {-1842,5653,"Leonard"},
        {-4207,-271,"Mariana"},
        {310,3751,"Leonard"},
        {-2422,-5895,"Mariana"},
        {-2006,-5708,"Mariana"},
        {-1,1,"Vice-Dale"},
        {-5164,3187,"Kelly"},
        {-7655,980,"Kelly"}
    }
    local duty
    function api.dutyReset() duty=nil end
    local riders={
        {"Mina","s_f_x_aa_factoryworker_00"},
        {"Eli","s_m_x_aa_deliverydriverfood_00"},
        {"Jules","s_f_x_aa_foodtruckstaff_00"}
    }
    local call=env.native
    local function rideBook(id)
        local key="ryde1_"..id
        local raw=vise.storage.get(key)
        local n,sum,total,tips=0,0,0,0
        if raw~=nil and raw~="" then
            if type(raw)~="string" then return end
            local a,b,c,d=raw:match("^r1,(%d+),(%d+),(%d+),(%d+)$")
            if not a then return end
            n,sum,total,tips=tonumber(a),tonumber(b),tonumber(c),tonumber(d)
            if n>=1000000 or sum<n or sum>5*n or total>2147483647 or tips>total then return end
        end
        return {key=key,raw=raw,id=id,n=n,sum=sum,total=total,tips=tips}
    end
    local function range(x,y,d)
        return math.sqrt((x-d[2])^2+(y-d[3])^2)
    end
    -- Field dispatch uses the pedestrian side of each surveyed stop. Neither
    -- the ride ledger nor its on-duty area is changed by a field assignment.
    local function countyAt(x,y)
        local best,county=math.huge,nil
        for _,point in ipairs(countyPoints) do
            local d=(point[1]-x)^2+(point[2]-y)^2
            if d<best then best,county=d,point[3] end
        end
        return county
    end
    local fields={
        {id="parcel",name="Parcel run",verb="SCAN",anim=0xA1784D18,pay=78,tip=5,
         hint="Match the code and delivery method",task="DELIVER PARCEL"},
        {id="road",name="Road survey",verb="LEVEL",anim=0xD5BA327D,pay=84,tip=6,
         hint="Set the rod, then time the reading",task="TAKE READING"},
        {id="line",name="Utility crew",verb="TEST",anim=0xA1784D18,pay=90,tip=7,
         hint="Identify the fault and tune the signal",task="CHECK LINE"}
    }
    function api.driverIncome(id,add)
        for _,job in ipairs(fields) do add("Field shifts",job.name,history(id,job)) end
        add("RydeMe","Rides incl. tips",rideBook(id))
    end
    -- Offline GPS observations at the assigned stops. No live GPS calls during dispatch.
    -- Values are metres. Unmeasured links retain their direct distance.
    local roadLengths={
        ["Xero Belville"]={["Belville West"]=450,["Vivi's Deli"]=450,["Belville East"]=650,["Paper Boys"]=800},
        ["Vivi's Deli"]={["Belville East"]=250,["Paper Boys"]=400,["Xero Belville"]=450},
        ["Paper Boys"]={["Belville East"]=250,["Vivi's Deli"]=400,["Belville West"]=450,["Xero Belville"]=800},
        ["Belville West"]={["Belville East"]=450,["Xero Belville"]=450,["Paper Boys"]=450},
        ["Belville East"]={["Paper Boys"]=250,["Vivi's Deli"]=250,["Belville West"]=450,["Xero Belville"]=650},
        ["Ambrosia"]={["Belville West"]=2650,["Vivi's Deli"]=2650,["Xero Belville"]=2650,["Belville East"]=2800},
        ["North Beach"]={["Atlantic Is."]=750,["Decor North"]=2750,["Waning Sands"]=2100,["Sands Market"]=2800},
        ["Decor North"]={["Paper Boys"]=1450,["Belville East"]=1750,["Xero Belville"]=1250,["Vivi's Deli"]=1550},
        ["Grayson"]={["Grayson West"]=400,["Mount Kalaga"]=2400,["Kalaga Market"]=2300,["Bunch Farms"]=4600},
        ["Mount Kalaga"]={["Kalaga Market"]=150,["Grayson"]=2400,["Bunch Farms"]=3650,["Grayson West"]=2850},
        ["Port Gellhorn"]={["Draper South"]=350,["Draper Island"]=550,["Bargain World"]=850,["Citrus Farms"]=3950},
        ["Capri"]={["Bargain World"]=3350,["Buckskin Swamp"]=3650,["Emerald Store"]=3950,["Port Gellhorn"]=4600},
        ["Watson Bay"]={["Watson West"]=2500,["Hamlet North"]=2550,["Hamlet South"]=2400,["Shoeless Keys"]=5100},
        ["Hamlet North"]={["Hamlet South"]=950,["Watson Bay"]=2550,["Shoeless Keys"]=3200,["Watson West"]=3150},
        ["Hamlet South"]={["Hamlet North"]=950,["Shoeless Keys"]=2300,["Watson Bay"]=2400,["Watson West"]=2800},
        ["Watson West"]={["Watson Bay"]=2500,["Hamlet South"]=2800,["Hamlet North"]=3150,["Permit Keys"]=10750},
        ["Permit Keys"]={["Watson West"]=10750,["Key Lento"]=4300,["Shoeless Keys"]=5900,["Hamlet South"]=8050},
        ["Shoeless Keys"]={["Key Lento"]=1600,["Hamlet South"]=2300,["Hamlet North"]=3200,["Watson West"]=5900},
        ["Key Lento"]={["Shoeless Keys"]=1600,["Hamlet South"]=3750,["Permit Keys"]=4300,["Watson West"]=7350},
        ["VC Airport"]={["Salton"]=1700,["Tequesta"]=1550,["Peacock Bay"]=2000,["Little Cuba"]=2200},
        ["Downtown"]={["Little Cuba"]=500,["Crosstown"]=1100,["Waxman Island"]=2500,["Tequesta"]=1400},
        ["Tequesta"]={["Peacock Bay"]=850,["Little Cuba"]=1550,["Downtown"]=1400,["VC Airport"]=1550},
        ["Peacock Bay"]={["Southside"]=700,["Tequesta"]=850,["VC Airport"]=2000,["Gloriana Key"]=1900},
        ["Southside"]={["Peacock Bay"]=700,["Tequesta"]=1750,["VC Airport"]=2400,["Gloriana Key"]=2650},
        ["Balsero"]={["Salton"]=950,["Rockridge"]=900,["Little Cuba"]=1700,["La Perle"]=1950},
        ["Salton"]={["Balsero"]=950,["Little Cuba"]=1300,["Rockridge"]=1150,["VC Airport"]=1700},
        ["Decor District"]={["Stockyard"]=350,["Bayside"]=650,["La Perle"]=950,["Catalan Island"]=1850},
        ["Stockyard"]={["Decor District"]=350,["Bayside"]=350,["La Perle"]=700,["Crosstown"]=1200},
        ["Bayside"]={["Stockyard"]=350,["La Perle"]=400,["Decor District"]=650,["Crosstown"]=850},
        ["Crosstown"]={["La Perle"]=650,["Catalan Island"]=650,["Bayside"]=850,["Downtown"]=1100},
        ["La Perle"]={["Bayside"]=400,["Crosstown"]=650,["Stockyard"]=700,["Decor District"]=950},
        ["Washington Is."]={["Washington Bch"]=450,["Penmarch Isle"]=750,["Oldby Island"]=1100,["Vice Beach"]=1400},
        ["Washington Bch"]={["Washington Is."]=450,["Penmarch Isle"]=900,["Oldby Island"]=1250,["Vice Beach"]=1550},
        ["Vice Beach"]={["Oldby Island"]=900,["Ocean Beach"]=1000,["Casanova Is."]=1200,["Washington Is."]=1400},
        ["Oldby Island"]={["Vice Beach"]=900,["Casanova Is."]=650,["Penmarch Isle"]=1200,["Washington Is."]=1100},
        ["Penmarch Isle"]={["Washington Is."]=750,["Washington Bch"]=900,["Oldby Island"]=1200,["Casanova Is."]=1850},
        ["Port Vice City"]={["Waxman Island"]=3850,["Downtown"]=2500,["Tequesta"]=2450,["Crosstown"]=2950},
        ["Ocean Beach"]={["Vice Beach"]=1000,["Oldby Island"]=1650,["Casanova Is."]=2000,["Waxman Island"]=2000},
        ["Rockridge"]={["Balsero"]=900,["La Perle"]=1650,["Salton"]=1150,["Little Cuba"]=1250},
        ["Little Cuba"]={["Downtown"]=500,["Salton"]=1300,["Rockridge"]=1250,["Tequesta"]=1550},
        ["Casanova Is."]={["Vespucci Is."]=400,["Oldby Island"]=650,["Catalan Island"]=700,["Penmarch Isle"]=1850},
        ["Vespucci Is."]={["Casanova Is."]=400,["Crosstown"]=950,["Oldby Island"]=1000},
        ["Waxman Island"]={["Port Vice City"]=3850,["Catalan Island"]=2100,["Vespucci Is."]=2400,["Crosstown"]=1450},
        ["Catalan Island"]={["Crosstown"]=650,["Casanova Is."]=700,["Bayside"]=1450},
        ["Gloriana Key"]={["Port Vice City"]=2300,["Peacock Bay"]=1900,["Tequesta"]=2900,["Southside"]=2650},
        ["Draper Island"]={["Draper South"]=250,["Port Gellhorn"]=550,["Bargain World"]=1450,["Citrus Farms"]=3900},
        ["Buckskin Swamp"]={["Emerald Store"]=2350,["Citrus Farms"]=3450,["Capri"]=3650,["Bargain World"]=5050},
        ["Atlantic Is."]={["North Beach"]=750,["Waning Sands"]=1950,["Decor North"]=2200,["Sands Market"]=2700},
        ["Grayson West"]={["Grayson"]=400,["Mount Kalaga"]=2850,["Kalaga Market"]=2850,["Bunch Farms"]=5000},
        ["Bunch Farms"]={["Kalaga Market"]=4250,["Mount Kalaga"]=3650,["Grayson"]=4600,["Grayson West"]=5000},
        ["North Impound"]={["Kalaga Market"]=1800,["Mount Kalaga"]=2000,["Millport"]=2650,["Trotman's"]=2750},
        ["Millport"]={["Trotman's"]=300,["North Impound"]=2650,["Bunch Farms"]=3550,["Kalaga Market"]=4400},
        ["Trotman's"]={["Millport"]=300,["North Impound"]=2750,["Bunch Farms"]=3700,["Kalaga Market"]=4550},
        ["Kalaga Market"]={["Mount Kalaga"]=150,["Bunch Farms"]=4250,["Grayson"]=2300,["North Impound"]=1800},
        ["Waning Sands"]={["Sands Market"]=650,["Sands North"]=1350,["Atlantic Is."]=1950,["Paper Boys"]=2550},
        ["Sands Market"]={["Waning Sands"]=650,["Sands North"]=750,["Paper Boys"]=2050,["Belville East"]=2250},
        ["Sands North"]={["Sands Market"]=750,["Waning Sands"]=1350,["Paper Boys"]=2850,["Belville East"]=3050},
        ["Emerald Store"]={["Citrus Farms"]=850,["Buckskin Swamp"]=2350,["Lola's Cantina"]=3700,["Bargain World"]=4650},
        ["Bargain World"]={["Port Gellhorn"]=850,["Draper South"]=1200,["Draper Island"]=1450,["Capri"]=3350},
        ["Citrus Farms"]={["Emerald Store"]=850,["Lola's Cantina"]=3200,["Buckskin Swamp"]=3450,["Bargain World"]=3800},
        ["Lola's Cantina"]={["Citrus Farms"]=3200,["Emerald Store"]=3700,["Draper South"]=4150,["Port Gellhorn"]=4400},
        ["Draper South"]={["Draper Island"]=250,["Port Gellhorn"]=350,["Bargain World"]=1200,["Citrus Farms"]=3700},
    }
    local function travelPay(metres)
        -- Quote only the assigned distance. No odometer, traffic or waiting bonus.
        -- First km at $60, the next four at $180, then highway legs at $100.
        local localM=math.min(metres,1000)
        local countyM=math.clamp(metres-1000,0,4000)
        local highwayM=math.max(0,metres-5000)
        return math.min(1800,math.floor((localM*6+countyM*18+highwayM*10)/100+.5))
    end
    local function dispatch(spec,r,x,y)
        local county=countyAt(x,y)
        local pool,legs={},{}
        for _,s in ipairs(stops) do
            if s[8]==county then
                -- Keep field workers clear of the outdoor tables at the deli.
                if s[1]=="Vivi's Deli" then table.insert(pool,{s[1],-1322.81,2895.01,11.36})
                else table.insert(pool,{s[1],s[5],s[6],s[7]+.94}) end
            end
        end
        check(#pool>=3,"No available route")
        local metres=0
        for i=1,3 do
            table.sort(pool,function(a,b)
                local da,db=range(x,y,a),range(x,y,b)
                if da==db then return a[1]<b[1] end
                return da<db
            end)
            local k=i==1 and 1 or 1+math.floor(r.n/(i==2 and 1 or 3))%math.min(3,#pool)
            local stop=table.remove(pool,k)
            if i>1 then
                local link=roadLengths[legs[i-1][1]]
                metres+=math.max(range(x,y,stop),link and link[stop[1]] or 0)
            end
            legs[i]=stop
            x,y=stop[2],stop[3]
        end
        local grade,raise,nextGrade=tier(r.n)
        local j=table.clone(spec)
        j.site=legs[1];j.legs=legs;j.county=county;j.radius=3.25
        -- Quote once on the two assigned legs. Approach distance, odometer,
        -- elapsed time and detours are deliberately excluded.
        j.grade=grade;j.nextGrade=nextGrade
        j.rate=spec.pay+raise
        j.allowance=travelPay(metres)
        j.pay=j.rate+j.allowance
        j.km=string.format("%.2f km est.",metres/1000)
        j.ordered=true;j.tickets={}
        for i,d in ipairs(legs) do
            local seed=math.floor(math.abs(d[2]*11+d[3]*7))+r.n*7+i*13
            if j.id=="parcel" then
                local code=100+seed%800
                local slot=1+seed%3
                local labels={"Box "..(code+10),"Box "..(code+1),"Box "..(code-1)}
                labels[slot]="Box "..code
                local mode=1+math.floor(seed/5)%3
                local methods={"Front desk","Locker","Signature"}
                j.tickets[i]={"#"..code.."   /   "..methods[mode],{slot,mode},nil,sets={labels,methods}}
            elseif j.id=="road" then
                local label=({"Curb","Drain","Shoulder"})[1+(i-1+r.n)%3]
                j.tickets[i]={label.." height",{},"Record",meter=1+seed%9,unit="cm"}
            else
                local fault=1+seed%3
                j.choices={"Reset breaker","Replace cable","Align antenna"}
                j.tickets[i]={({"Breaker tripped","Cable split","Signal drift"})[fault],{fault},nil,
                    meter=1+math.floor(seed/3)%9,unit="dB"}
            end
        end
        return j
    end
    local function fieldBoard(id)
        local ok,x,y=Nav.player_coords()
        check(ok,"Location unavailable")
        local area=countyAt(x,y)
        local list={}
        for _,spec in ipairs(fields) do
            local r=history(id,spec)
            if r then
                local j=dispatch(spec,r,x,y)
                table.insert(list,{j.name,function()
                    local function start()
                        local located,u,v=Nav.player_coords()
                        check(located and countyAt(u,v)==area,"County changed. Reopen Work.")
                        clockIn(j,r)
                    end
                    page({{"Start route",start,j.km.." / "..env.cash(j.pay).." + bonus"},
                        {"01   "..j.legs[1][1],nil,j.hint},
                        {"02   "..j.legs[2][1],nil,"Complete each stop on foot"},
                        {"03   "..j.legs[3][1],nil,"Paid after the last stop"},
                        {"Route pay / "..env.cash(j.pay),nil,env.cash(j.rate).." base + "..env.cash(j.allowance).." travel"},
                        {"Clean stop / +"..env.cash(j.tip),nil,"$60 for the first km"},
                        {"County travel",nil,"Next 4 km / $180 per km"},
                        {"Beyond 5 km",nil,"$100/km / $1800 travel cap"},
                        {j.grade.." / "..j.nextGrade,nil,r.n.." shifts / "..r.perfect.." perfect / "..env.cash(r.total)},
                        {"Back",function() end}},j.name)
                end,j.km.." / "..env.cash(j.pay).." + bonus"})
            else
                table.insert(list,{spec.name,nil,"Payment needs review"})
            end
        end
        table.insert(list,{"Back",function() end})
        page(list,area.." / Field shifts")
    end
    local function seat(v)
        return call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32,b->h",v,0,false)
    end
    local function driving(p,v)
        return v and call("VEHICLE::GET_DRIVER_OF_VEHICLE","h->h",v)==p
            and call("PED::IS_PED_IN_VEHICLE","h,h,b->b",p,v,false)==true
    end
    local function hasRoom(v)
        if not v or call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",v,0)~=true then return false end
        local h=call("ENTITY::GET_ENTITY_MODEL","h->u64",v)
        return h and call("VEHICLE::IS_THIS_MODEL_A_CAR","u64->b",h)==true
    end
    local function unload(a)
        if a.requested then
            call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",a.hash)
            a.requested=nil
        end
    end
    function api.releaseRide(a,success)
        unload(a)
        if a.sent and not a.h then a.h=env.findPed(a,1.65) end
        if not ours(a) then return end
        if success then
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",a.h,false)
            call("TASK::TASK_WANDER_STANDARD","h,f32,i32->",a.h,10,0)
            call("ENTITY::SET_PED_AS_NO_LONGER_NEEDED","buf->",buffer.fromstring(a.h))
        else
            -- Only a newly created, model-checked mission pedestrian is ours.
            call("PED::DELETE_PED","buf->",buffer.fromstring(a.h))
        end
        a.h=nil
    end
    flow:state("ride",{on_enter=routeTo,on_exit=clearRoute})
    -- Quote a guaranteed minimum. Meter only verified passenger travel.
    -- Slot 3 belongs to our route. Sample its initial length once near the
    -- pickup so reroutes never increase the allowance. Missing GPS is OK.
    local function minimum(d)
        return 34+math.floor(d*.068)
    end
    local function meter(a,ds,dt)
        if not a.cap then
            local d=a.direct
            if a.inCar>=.4 and a.inCar<=2.5 and a.metres<36 then
                local gps=call("PATH::_GET_ROUTE_LENGTH_IN_GPS_SLOT","i32->f32",3)
                if type(gps)=="number" and gps>=d*.90 and gps<=d*4+60 then
                    a.cap=math.clamp(gps+a.metres+15,d,d*2.25)
                    vise.log("TC Ryde | GPS "..math.floor(gps).." m / allowance "..math.floor(a.cap).." m")
                end
            end
            if not a.cap and (a.inCar>=2.5 or a.metres>=36) then a.cap=d*1.5 end
        end
        local used=math.min(ds,math.max(0,(a.cap or a.direct)-a.metres))
        if ds>.05 and used>0 then
            a.meter+=math.min(.20*used,1.85*dt*used/ds)
            a.fare=math.max(a.fare,34+math.floor(a.meter))
        end
    end
    local function book(r,from,to,rider,fare)
        check(not active and not panel,"Finish your current shift")
        valid(r)
        check(duty and duty.id==r.id and (not duty.county or (from[8]==duty.county and to[8]==duty.county)),"Start a new shift")
        local p=env.ped()
        check(p and controlled(),"Return to free roam")
        local v=env.vehicle()
        if v then check(driving(p,v) and hasRoom(v),"Drive a car with the front passenger seat free") end
        local hash=string.lower(env.model(rider[2]))
        check(call("STREAMING::IS_MODEL_VALID","u64->b",hash)==true,"Rider unavailable")
        active={ryde=true,r=r,from=from,to=to,dest=from,step=1,elapsed=0,clock=0,
            name=rider[1],hash=hash,driver=p,label="Pick up "..rider[1],phase="pickup",fare=fare,
            direct=range(from[2],from[3],to),meter=0,
            limit=1200+range(from[2],from[3],to)*.24,score=5,rest=0,notice=0,cool=0,wait=0,inCar=0}
        if not flow:start("ride") or not flow:is_running() then stop();error("Route unavailable",0) end
        vise.log("TC Ryde | pickup "..rider[1].." at "..from[1].." to "..to[1])
    end
    local function offer(r,from,to,rider,fare)
        page({{"Accept trip",function() book(r,from,to,rider,fare) end,env.cash(fare).." minimum + tip / Front seat"},
            {"Pickup / "..from[8],nil,from[1]},{"Drop-off / "..to[8],nil,to[1]},
            {"Metered fare",nil,"Only while moving / Route capped"},
            {"Park at both stops",nil,"Wait for your rider to get in and out"},
            {"Back",function() end}},rider[1].." / Ride request")
    end
    function api.ryde(replace)
        local a=active
        if a and a.payout then
            page({{"Back",function() end,"Saving / "..env.cash(a.payout.amount).." pay pending"}},"Job complete")
            return
        end
        if a then
            if not a.ryde then
                page({{"Back",function() end,"End your current job in Work first"}},"On duty")
                return
            end
            page({{"Show route",function() check(active==a,"Trip ended");routeTo() end,a.label.." / "..a.dest[1]},
                {a.name.." / "..env.cash(a.fare),nil,a.from[1].." to "..a.to[1]},
                {"Cancel trip",function()
                    page({{"Back",function() end},{"End without pay",function()
                        check(active==a,"Trip ended");stop();say("Trip cancelled")
                    end}},"Cancel trip?")
                end,"No partial fare"},{"Back",function() end}},"Current ride")
            return
        end
        local id=Bank.account
        check(id,"BuckMe unavailable")
        local r=rideBook(id)
        if not r then
            page({{"Back",function() end,"Check your last BuckMe deposit"}},"Payment needs review")
            return
        end
        local function stats()
            return {r.n==0 and "New driver" or string.format("%.1f / 5   -   %d %s",r.sum/r.n,r.n,r.n==1 and "trip" or "trips"),nil,
                env.cash(r.total).." earned / "..env.cash(r.tips).." in tips"}
        end
        local function location()
            local ok,x,y=Nav.player_coords()
            check(ok,"Location unavailable")
            return x,y
        end
        local function region() return countyAt(location()) end
        if duty and duty.id~=id then duty=nil end
        if not duty then
            local here=region()
            local function clockIn(scope)
                check(not active and not duty and controlled(),"Reopen RydeMe in free roam")
                valid(r)
                if scope then check(region()==here,"Region changed. Reopen RydeMe.") end
                duty={id=id,county=scope,batch=0}
                vise.log("TC Ryde | on duty "..(scope or "Statewide"))
                api.ryde(true)
            end
            page({{"Start local shift",function() clockIn(here) end,here.." County / both stops"},
                {"Start statewide",function() clockIn(nil) end,"All counties / long trips possible"},
                stats(),{"Back",function() end}},"RydeMe shifts",replace)
            return
        end
        local shift=duty
        local pool,sorted={},{}
        local x,y=location()
        for _,s in ipairs(stops) do
            if not shift.county or s[8]==shift.county then
                table.insert(pool,s)
                table.insert(sorted,{i=#pool,d=range(x,y,s)})
            end
        end
        table.sort(sorted,function(a,b) return a.d<b.d or (a.d==b.d and a.i<b.i) end)
        local function guard()
            check(duty==shift and not active,"Reopen RydeMe")
            valid(r)
        end
        local function distance(d)
            return d<1000 and math.floor(d).." m" or string.format("%.1f km",d/1000)
        end
        local function board(first,swap)
            local list={}
            local last=math.min(first+3,#pool)
            for idx=first,last do
                local i=sorted[idx].i
                local from=pool[i]
                -- Cycle every other stop once before repeating a destination.
                local n=r.n+shift.batch
                local to=pool[(i+n%(#pool-1))%#pool+1]
                local rider=riders[(i-1+n)%#riders+1]
                local fare=minimum(range(from[2],from[3],to))
                table.insert(list,{rider[1].." / "..env.cash(fare).."+ / "..distance(sorted[idx].d),function()
                    guard()
                    offer(r,from,to,rider,fare)
                end,from[1].." > "..to[1]})
            end
            table.insert(list,{"New requests",function()
                guard();shift.batch=(shift.batch+1)%(#pool-1);board(first,true)
            end,"Change destinations at these stops"})
            if last<#pool then table.insert(list,{"Next",function() guard();board(last+1,true) end,"More pickups"}) end
            if first>1 then table.insert(list,{"Previous",function() guard();board(first-4,true) end,"Closer pickups"}) end
            table.insert(list,{"End shift",function()
                guard();duty=nil;vise.log("TC Ryde | off duty");api.ryde(true)
            end,"Change your service area"})
            table.insert(list,stats())
            table.insert(list,{"Back",function() end})
            page(list,(shift.county or "Statewide").." / "..first.."-"..last.." of "..#pool,swap)
        end
        board(1,replace)
    end
    local function spawnRider(a)
        if a.sent then
            a.h=env.findPed(a,1.65)
            if not ours(a) then a.h=nil;return end
            unload(a)
            call("ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY","h,b->b",a.h,false)
            call("ENTITY::SET_ENTITY_VISIBLE","h,b->",a.h,true)
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",a.h,true)
            a.phase="waiting";a.wait=0
            vise.log("TC Ryde | rider waiting "..a.name)
            return
        end
        if not a.requested then
            call("STREAMING::REQUEST_MODEL","u64->",a.hash)
            a.requested=true;return
        end
        if call("STREAMING::HAS_MODEL_LOADED","u64->b",a.hash)~=true then return end
        local d=a.from
        for _,off in ipairs({0,2,-2,4,-4}) do
            -- Stay parallel to the curb for alternate waiting positions.
            local gap=range(d[5],d[6],d)
            local u,b=d[5]+off*(d[6]-d[3])/gap,d[6]-off*(d[5]-d[2])/gap
            local f=env.floor(u,b,d[7])
            if f and math.abs(f-d[7])<.65 and env.nearby({u,b,f+.9},1,1.3)==0
                and env.nearby({u,b,f+.9},2,1.7)==0 and env.nearby({u,b,f+.9},3,.4)==0 then
                a.x,a.y,a.z=u,b,f+.94
                local other,ok=env.findPed(a,7)
                if ok and not other and call("VISE::_CREATE_PED","u64,v3,f32->i32",a.hash,u,b,f+.1,0)==1 then
                    a.sent=true;return
                end
            end
        end
    end
    local function tip(a)
        return math.floor(a.fare*({0,0,.05,.12,.25})[a.score]+.5)
    end
    -- A verified completion releases the scene immediately. Keep only one
    -- unpaid result while the game saves. Retire it before the first wallet
    -- attempt so an uncertain result can never be sent a second time.
    local function releasePayout(a)
        local p,r=a.payout,a.r
        check(a==active and flow:is_running() and env.ped()==a.driver and free()
            and Bank.owner()==r.id and call("ENTITY::IS_ENTITY_DEAD","h->b",a.driver)==false,
            "Payment interrupted / no transfer")
        if call("MISC::_IS_SAVE_IN_PROGRESS","->b")~=false then return end
        env.refresh()
        valid(r)
        active=nil
        a.payout=nil
        flow:complete(p.amount)
        Bank.settle(p.raw,p.amount,r.key,r.raw,p.label,a)
        env.refresh()
        p.confirm()
    end
    local function completeJob(a,amount,raw,label,confirm)
        if a.ryde then api.releaseRide(a,true) else dismiss();api.endField(a) end
        clearRoute()
        a.payout={amount=amount,raw=raw,label=label,confirm=confirm}
        a.elapsed=0
        releasePayout(a)
    end
    local function finishRide(a)
        local r=a.r
        local extra=tip(a)
        local due=a.fare+extra
        check(Bank.valid(r.total+due),"Driver earnings limit")
        local raw=table.concat({"r1",r.n+1,r.sum+a.score,r.total+due,r.tips+extra},",")
        completeJob(a,due,raw,"RydeMe",function()
            local result=a.score.."/5  /  "..env.cash(a.fare).." fare + "..env.cash(extra).." tip"
            say("RydeMe  "..result..". Save your game.")
            vise.log("TC Ryde | paid "..due.." "..result.." metres="..math.floor(a.metres).." direct="..math.floor(a.direct).." cap="..math.floor(a.cap or a.direct).." onboard="..math.floor(a.inCar))
        end)
    end
    local function grade(a,speed,x,y,dt)
        local ds=math.sqrt((x-a.lastX)^2+(y-a.lastY)^2)
        check(ds<=math.max(12,(speed+a.speed+15)*dt),"Route interrupted")
        a.inCar+=dt
        meter(a,ds,dt)
        a.metres+=ds
        local hit=call("ENTITY::HAS_ENTITY_COLLIDED_WITH_ANYTHING","h->b",a.car)
        local body=call("VEHICLE::GET_VEHICLE_BODY_HEALTH","h->f32",a.car)
        local reason,cost
        if body and a.body and a.body-body>.006 then reason="Vehicle damage";cost=2
        elseif hit and a.hit==false and a.speed>3 then reason="Impact";cost=1
        elseif a.speed>8 and (a.speed-speed)/dt>9.5 then reason="Hard braking";cost=1 end
        a.fast=speed>32 and a.fast+dt or 0
        if a.fast>4 then reason=reason or "Excess speed";cost=cost or 1;a.fast=0 end
        if cost and a.cool<=0 and a.score>1 then
            a.score=math.max(1,a.score-cost);a.cool=3;a.notice=2.5;a.reason=reason
            vise.log("TC Ryde | "..reason.." score="..a.score)
        end
        a.hit=hit;a.body=body;a.speed=speed;a.lastX=x;a.lastY=y
    end
    local function rideTick(a,dt)
        local p=a.driver
        check(p==env.ped() and free() and Bank.owner()==a.r.id and flow:is_running()
            and call("ENTITY::IS_ENTITY_DEAD","h->b",p)==false,"Ride interrupted")
        local ok,x,y,z=Nav.player_coords()
        check(ok,"Location unavailable")
        a.clock+=dt;a.wait+=dt;a.notice-=dt;a.cool-=dt
        check(a.clock<a.limit,"Ride expired")
        local v=env.vehicle()
        local distance=range(x,y,a.dest)
        local near=distance<=15 and math.abs(z-a.dest[4])<=4
        a.distance=math.floor(distance)
        local speed=v and call("ENTITY::GET_ENTITY_SPEED","h->f32",v)
        local parked=near and speed and speed<.75 and driving(p,v)
        a.rest=parked and a.rest+dt or 0
        if a.phase=="pickup" then
            if distance>45 or math.abs(z-a.from[4])>8 then
                check(not a.sent,"Left the pickup")
                unload(a);a.wait=0;a.hint=nil;return
            end
            if not a.sent and (not driving(p,v) or not hasRoom(v)) then
                unload(a);unload(a);a.hint="Drive a car with a free front seat";a.wait=0;return
            end
            check(a.wait<16,"Pickup blocked. Try another request.")
            a.hint="Finding "..a.name.." at the curb"
            spawnRider(a)
            return
        end
        check(ours(a) and call("ENTITY::IS_ENTITY_DEAD","h->b",a.h)==false,"Passenger unavailable")
        if a.phase=="waiting" then
            check(a.wait<150 and distance<110,"Passenger left")
            a.hint="Stop near the pickup marker"
            if not parked or a.rest<1 then return end
            if not hasRoom(v) then a.hint="Free the front passenger seat";return end
            a.phase="approach";a.wait=0;a.car=v;a.hint="Stay parked while "..a.name.." gets in"
            local doors=call("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS","h->i32",v)
            a.coupe=not doors or doors<6
            vise.log("TC Ryde | approach "..a.name.." doors="..tostring(doors))
        end
        check(v==a.car and driving(p,v) and speed,"Driver left the car")
        if a.phase=="approach" then
            check(parked and a.wait<20,"Keep the passenger door clear")
            local u,b,c=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",a.h,true)
            local close=u and (u-x)^2+(b-y)^2<3.6^2 and math.abs(c-z)<2
            -- Use the normal path to the car. On coupes the default entry task
            -- can force the driver out. End that task before either door opens.
            if seat(v)==a.h then
                a.phase="boarding";a.wait=0
            elseif a.coupe and close then
                check(hasRoom(v),"Seat taken")
                if a.walking then call("TASK::CLEAR_PED_TASKS_IMMEDIATELY","h,b,b->",a.h,false,false) end
                call("PED::SET_PED_INTO_VEHICLE","h,h,i32,b,b->",a.h,v,0,false,false)
                a.phase="boarding";a.wait=0
                vise.log("TC Ryde | coupe passenger placement "..a.name)
            elseif not a.walking then
                check(hasRoom(v),"Seat taken")
                call("TASK::TASK_ENTER_VEHICLE","h,h,i32,i32,f32,i32,u64,i32->",a.h,v,18000,0,1,0,0,0)
                a.walking=true
                if not a.coupe then a.phase="boarding";a.wait=0 end
            end
            return
        end
        local inSeat=seat(v)==a.h and call("PED::IS_PED_IN_VEHICLE","h,h,b->b",a.h,v,false)==true
        if a.phase=="boarding" then
            check(near and speed<2 and a.wait<22,"Pickup interrupted")
            if not inSeat then return end
            a.phase="trip";a.wait=0;a.step=2;a.dest=a.to;a.label="Drop off "..a.name
            a.metres=0;a.fast=0;a.speed=speed;a.lastX=x;a.lastY=y;a.rest=0
            a.body=call("VEHICLE::GET_VEHICLE_BODY_HEALTH","h->f32",v)
            a.hint="Drive smoothly for a better tip"
            routeTo()
            vise.log("TC Ryde | passenger verified "..a.name.." seat=0")
        elseif a.phase=="trip" then
            check(inSeat,"Passenger left before arrival")
            grade(a,speed,x,y,dt)
            a.hint=near and "Park and wait for your rider" or "Drive smoothly for a better tip"
            if a.rest<1.35 then return end
            check(a.inCar>5 and a.metres>=range(a.from[2],a.from[3],a.to)*.75,"Trip distance incomplete")
            a.phase="exit";a.wait=0;a.hint="Wait for "..a.name.." to exit"
            a.stopX,a.stopY=x,y
            call("TASK::TASK_LEAVE_VEHICLE","h,h,i32,h,u64,i32->",a.h,v,0,string.rep(string.char(0),16),0,0)
        else
            -- Allow a moment to settle after a curb bump. Never pay while
            -- rolling, after leaving the stop or with the passenger aboard.
            check(near and speed<2 and (x-a.stopX)^2+(y-a.stopY)^2<=3^2 and a.wait<18,"Drop-off interrupted")
            if not parked then a.hint="Hold the brake for drop-off";return end
            a.hint="Wait for "..a.name.." to exit"
            if inSeat or call("PED::IS_PED_ON_FOOT","h->b",a.h)~=true then return end
            local u,b,c=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",a.h,true)
            check(u and range(u,b,a.to)<21 and math.abs(c-a.to[4])<4,"Passenger missed drop-off")
            finishRide(a)
        end
    end
    function api.drawRide(ui)
        if api.roomCut then
            local sw,sh=ui.viewport_size()
            ui.draw_rect(0,0,sw,sh,0,0,0,math.min(1,api.roomCut*3.4),0)
            return
        end
        local a=active
        if a and a.payout then
            local w,h=ui.viewport_size()
            ui.draw_text(math.floor(w*.045),math.floor(h*.17),"Saving / "..env.cash(a.payout.amount).." pay pending",1,1,1,1)
            return
        end
        if a and a.night then api.nightHUD(ui,a);return end
        if a and a.job and not panel then
            local w,h=ui.viewport_size()
            local x,y=math.floor(.045*w),math.floor(.17*h)
            ui.draw_rect(x,y,326,100,.035,.065,.079,.95,9)
            ui.draw_rect(x+15,y+12,4,16,1,.7,.36,1,2)
            ui.draw_text(x+26,y+12,a.job.name.."    /    "..a.step.." of 3",1,.83,.57,1)
            local hint=a.dest[1].."   /   Approach on foot"
            if a.waitSave then hint="Saving / pay pending"
            elseif a.exchange then hint="Signing off with "..a.receipt[1]
            elseif a.finished then
                local destination=a.van and "Speedo rear" or (a.receipt and a.receipt[1])
                hint=a.label..(destination and " / "..destination or "")..(a.remaining and a.receipt and "  "..a.remaining.."m" or "")
            elseif a.job.id=="dock" and a.step>1 then hint="Next ticket / Paper Boys dispatch"
            elseif not a.job.legs and a.step>1 then hint=a.label.." / Return to station" end
            ui.draw_text(x+15,y+39,hint,.96,.97,.96,1)
            ui.draw_text(x+15,y+67,env.cash(a.wage)..(a.job.legs and " route  +  " or " base  +  ")..env.cash((a.bonus or 0)+(a.extra or 0)+(a.servicePay or 0)).." bonus",.55,.93,.79,1)
            if a.queued and a.queued>0 then ui.draw_text(x+219,y+67,a.queued.." waiting",1,.82,.56,1) end
            return
        end
        if not a or not a.ryde then return end
        local w,h=ui.viewport_size()
        local x,y=math.floor(.045*w),math.floor(.17*h)
        ui.draw_rect(x,y,348,121,.065,.05,.115,.96,9)
        ui.draw_rect(x+14,y+14,4,17,.68,.5,1,1,2)
        ui.draw_text(x+26,y+14,"RydeMe   /   "..a.label,.86,.78,1,1)
        ui.draw_text(x+15,y+40,a.dest[1].."   /   "..(a.distance or 0).." m",1,1,1,1)
        ui.draw_text(x+15,y+64,a.notice>0 and a.reason or a.hint or "Drive to the pickup marker",1,.85,.63,1)
        ui.draw_text(x+15,y+91,env.cash(a.fare).." fare    "..a.score.." / 5    "..env.cash(tip(a)).." possible tip",.54,.95,.8,1)
    end
    -- A staffed shop can cover a wholesale invoice and a normal shift wage.
    -- No money or inventory is reserved before the physical handoff.
    local function supplierQuote(r)
        local wage=r.track.routes[1][2]
        return wage,supplies[r.i].unit*BATCH+wage
    end
    local function canDispatch(r)
        local _,bill=supplierQuote(r)
        return r.fee>0 and r.staff>0 and r.eta==0 and r.stock<=BATCH
            and r.stock+BATCH<=capacity(r) and r.safe>=bill
    end
    local function begin(r,j,freight)
        check(not active,"Finish your current shift")
        -- The phone may have been open across a payroll checkpoint. Keep
        -- the original eligibility and wage, but accept newer trading time.
        if r.raw~=vise.storage.get(r.key) then
            local fresh=read(r.id,r.i)
            check(fresh.n==r.n and fresh.fee==r.fee,"Reopen Work")
            r=fresh
        end
        valid(r)
        local route=r.track.routes[j]
        if freight then
            local supply=supplies[r.i]
            check(r.fee>0 and r.eta==0 and r.stock+BATCH<=capacity(r),"Check storage")
            if freight=="dispatch" then
                check(canDispatch(r),"Check shop stock and safe")
            else
                check(env.balance()>=supply.unit*BATCH,"Insufficient BuckMe funds")
            end
            route={supply.goods,supply.unit*BATCH,supply.supplier,r.i==1 and 1 or 3}
        end
        check(route and (freight or j<3 or r.fee>0),"Business required")
        active={r=r,route=route,freight=freight,step=1,wage=freight and -route[2] or pay(r,route),elapsed=0}
        if freight=="dispatch" then
            active.wage,active.invoice=supplierQuote(r)
        end
        if not flow:start("collect") or not flow:is_running() then
            stop()
            error("Cannot start shift. Check GPS.",0)
        end
    end
    -- After hours. Use the same flow, navigation, scenario and BuckMe lifecycle.
    do
    local call=env.native
    local models={dance="0x6b13b6b43f959856",contract="0xfbf1dae41545b75d"}
    local function isRole(role)
        local ped=env.ped()
        local h=ped and call("ENTITY::GET_ENTITY_MODEL","h->u64",ped)
        return type(h)=="string" and string.lower(h)==models[role]
    end
    -- Reported solo prices plus explicit job balance rules. Each booking stores its actual club and quoted rate.
    local venues={
        {id="delights",site={"Delights",-6373,3577,7.63},district="Port Gellhorn",pay=0,tip=5,fee=40,privateTip=10,style="Hip hop",anim=0x2D4B22B4,interval=1.46},
        {id="hearts",site={"Jack of Hearts",-700,1201,3.56},district="Crosstown",pay=0,tip=50,stack=500,fee=1000,privateTip=50,style="Latin",anim=0x562CB17D,interval=1.34},
        {id="nine",site={"Nine1Nine",-679,475,3.57},district="Downtown",pay=150,tip=0,fee=300,privateTip=50,style="Techno",anim=0x7785B0CE,interval=1.22}
    }
    local contracts={
        {id="redline",name="Redline",site={"Belville West",-1421.1,2846.5,10.33},pay=285,model="s_m_m_aa_bouncerhigh_00"},
        {id="switch",name="Switch",site={"Port Gellhorn",-6576.33,3581.35,4.82},pay=330,model="s_m_x_aa_bouncerlow_00"},
        {id="vapor",name="Vapor",site={"North Beach",1414,2623.1,3.02},pay=375,model="s_m_m_aa_bouncerhigh_00"}
    }
    local offer
    local function record(id,c,mode)
        return history(id,{id="night_"..c.id.."_"..mode})
    end
    local function quote(c,mode)
        if mode=="private" then return c.fee,c.privateTip,8 end
        if mode=="contract" then return c.pay,0,0 end
        return c.pay,c.tip,12
    end
    local function earnedTips(a,hits)
        if a.mode=="private" then return math.floor(hits/2)*a.tip end
        return math.min(a.tip*hits,a.club.stack or math.huge)
    end
    local function rate(c,mode,base)
        if mode=="contract" then return env.cash(base).." for marked rival" end
        if mode=="private" then return env.cash(base).." + "..env.cash(c.privateTip).." per 2 hits" end
        if c.tip==0 then return env.cash(c.pay).." house fee" end
        return env.cash(c.tip).."/hit"..(c.stack and " up to "..env.cash(c.stack) or "")
    end
    local function requestChance(hits)
        return hits==12 and 60 or hits>=9 and 35 or 0
    end
    local function begin(id,c,mode,bonus)
        local role=mode=="contract" and "contract" or "dance"
        check(isRole(role) and controlled() and not duty,"Go off duty and use the correct character")
        check(not active and not panel,"Finish your shift")
        local r=record(id,c,mode)
        check(r,"Check your Work history")
        valid(r)
        if bonus then check(offer==bonus and bonus.id==id and bonus.c==c and bonus.left>0,"This request expired") end
        local pay,tip,count=quote(c,mode)
        if bonus then pay+=bonus.extra end
        local d=c.site
        local label=mode=="contract" and "LOCATE "..string.upper(c.name) or mode=="private" and "ENTER PRIVATE ROOM" or "START STAGE SET"
        active={night=role,mode=mode,club=c,r=r,step=1,dest=d,elapsed=0,clock=0,driver=env.ped(),
            base=pay,tip=tip,count=count,label=label,wage=pay,route={c.name or c.site[1],pay,1}}
        if not flow:start("localjob") or not flow:is_running() then stop();error("Route unavailable",0) end
        offer=nil
        vise.log("TC Night | start "..c.id.." "..mode.." base="..pay.." tip="..tip)
    end
    local function details(id,c)
        local list={{c.district,nil,c.style.." / Club dancer"}}
        for _,mode in ipairs({"stage","private"}) do
            local pay,tip,count=quote(c,mode)
            local r=record(id,c,mode)
            local function book() begin(id,c,mode) end
            table.insert(list,{mode=="stage" and "Stage set" or "Private dance",r and book or nil,
                rate(c,mode,pay).." / "..count.." beats"})
        end
        table.insert(list,{"Tips",nil,"Hit half the cues to get paid. A on the beat."})
        table.insert(list,{"Private requests",nil,"9/12 or better can earn a follow-up."})
        table.insert(list,{"Back",function() end})
        page(list,c.site[1])
    end
    function api.nightPage(id)
        local list={}
        if isRole("dance") then
            local request=offer
            if request and request.id==id and request.left>0 then
                table.insert(list,{"Accept private request",function() begin(id,request.c,"private",request) end,
                    request.c.site[1].." / +"..env.cash(request.extra).." / "..math.ceil(request.left).."s"})
                table.insert(list,{"Decline request",function() if offer==request then offer=nil end;say("Stage pay kept") end,"Keep your stage pay"})
            end
            for _,c in ipairs(venues) do
                table.insert(list,{c.site[1],function() details(id,c) end,c.district.." / "..rate(c,"stage",c.pay)})
            end
        elseif isRole("contract") then
            for _,c in ipairs(contracts) do
                local r=record(id,c,"contract")
                table.insert(list,{c.name,r and function()
                    page({{"Accept contract",function() begin(id,c,"contract") end,env.cash(c.pay).." / "..c.site[1]},
                        {"Assignment",nil,"Only your marked rival counts."},
                        {"Completed",nil,r.n.." jobs / "..env.cash(r.total)},
                        {"Back",function() end}},c.name)
                end or nil,c.site[1].." / "..env.cash(c.pay)})
            end
        else error("Return as Lucia or Jason",0) end
        table.insert(list,{"Back",function() end})
        page(list,isRole("dance") and "Club dancer" or "Hitman")
    end
    function api.nightIncome(id,add)
        for _,c in ipairs(venues) do
            add("After hours",c.site[1].." / stage",record(id,c,"stage"))
            add("After hours",c.site[1].." / private",record(id,c,"private"))
        end
        for _,c in ipairs(contracts) do add("After hours",c.name,record(id,c,"contract")) end
    end
    function api.nightRow(id)
        if isRole("dance") then
            return {"After hours",function() api.nightPage(id) end,offer and offer.id==id and "Private request waiting" or "Lucia / Club dancer"}
        elseif isRole("contract") then
            return {"After hours",function() api.nightPage(id) end,"Jason / Hitman contracts"}
        end
    end
    local function authorized(a)
        return a==active and a.driver==env.ped() and isRole(a.night) and Bank.owner()==a.r.id and free()
            and flow:is_running() and call("ENTITY::IS_ENTITY_DEAD","h->b",a.driver)==false
    end
    -- Local booth measurements for build 1.0.2.1. Seat root, floor, patron
    -- heading in radians, room key, camera XY. Never claim an ambient actor.
    local seats={
        delights={
            {-6382.36,3559.61,6.69,4.712,3453823951,-6381.27,3558.06},
            {-6379.14,3560.06,6.69,1.571,3453823951,-6380.49,3561.79}},
        nine={{-672.25,506.80,6.63,1.571,1017770724,-674.79,505.64}},
        hearts={
            {-679.68,1228.62,5.62,3.62,1543972018,-677.34,1227.85},
            {-681.65,1228.78,5.62,1.28,1543972018,-683.72,1227.38},
            {-683.27,1230.93,5.62,2.70,1543972018,-685.26,1229.80},
            {-676.39,1226.90,5.62,1.13,1543972018,-678.57,1225.79}}
    }
    local dict=vise.joaat("scripted@non_interactive_events@club@delights@private_dance@dancer_private_dance")
    local function clip(id) return vise.joaat("loop_front_1m_1f_ped_"..id) end
    -- Build 1.0.2.1 ScriptedAnimParams. Request a finite loop so a host interruption cannot leave a permanent task.
    local function playRole(h,c,ms)
        local params=buffer.create(0x90)
        buffer.writeu32(params,8,dict)
        buffer.writeu32(params,12,c)
        buffer.writef32(params,0x14,1)
        buffer.writef32(params,0x18,1)
        buffer.writef32(params,0x20,.25)
        buffer.writef32(params,0x24,.25)
        buffer.writei32(params,0x28,ms)
        buffer.writeu32(params,0x38,1)
        buffer.writef32(params,0x50,-1)
        call("TASK::PLAY_ENTITY_SCRIPTED_ANIM","h,buf->",h,params)
    end
    local function readRole(h,c)
        local playing=call("ENTITY::IS_ENTITY_PLAYING_ANIM","h,u32,u32,i32->b",h,dict,c,3)
        local phase=call("ENTITY::GET_ENTITY_ANIM_CURRENT_TIME","h,u32,u32->f32",h,dict,c)
        return playing,phase
    end
    local patron,performer=clip("01"),clip("00")
    local function frame(camEnv,spot)
        local h=camEnv.create_camera(vise.joaat("DEFAULT_SCRIPTED_CAMERA"),true)
        if not h or h<=0 then return end
        local dx,dy=spot[1]-spot[6]-.3*math.sin(spot[4]),spot[2]-spot[7]+.3*math.cos(spot[4])
        local angle=math.atan2(-dx,dy)
        local tilt=math.atan2(-.45,math.sqrt(dx*dx+dy*dy))
        if camEnv.set_cam_coord(h,spot[6],spot[7],spot[3]+1.45,true)
          and camEnv.set_cam_rot(h,tilt,0,angle,2,true)
          and camEnv.set_cam_fov(h,spot[5]==3453823951 and 70 or 62)

          and camEnv.render_script_cams(true,false,0,true,false,0) then return h end
        camEnv.destroy_cam(h,false)
    end
    local function roomKey(h)
        return call("INTERIOR::GET_ROOM_KEY_FROM_ENTITY","h->u32",h)
    end
    local function mark(b)
        return b[1]-.65*math.sin(b[4]),b[2]+.65*math.cos(b[4]),b[3]+.94
    end
    local function available(b)
        local x,y,z=mark(b)
        local f=env.floor(x,y,b[3])
        return f and math.abs(f-b[3])<.15 and env.nearby({b[1],b[2],z-.28},1,.61)==0
            and env.nearby({x,y,z},1,.62)==0
    end
    local function atBooth(a)
        local b=a.booth
        if not b or roomKey(a.driver)~=b[5] then return false end
        local x,y,z=mark(b)
        local ok,u,v,w=Nav.player_coords()
        return ok and (x-u)^2+(y-v)^2<.49 and math.abs(z-w)<.5
    end
    function api.leaveBooth(a)
        if not a.privateSetup then return end
        if a.entered and free() then api.roomCut=.38 end
        a.privateSetup=nil
        local H=env.scene
        if a.cam then
            H.render_script_cams(false,false,0,true,false,0)
            H.destroy_cam(a.cam,false);a.cam=nil
        end
        if a.started and a.driver==env.ped() then
            call("TASK::STOP_ANIM_TASK","h,u32,u32,f32->",a.driver,dict,performer,.22)
        end
        if a.person and ours(a.person) then
            call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",a.person.h,false)
        end
        if a.entered and a.driver==env.ped() and free() and Bank.owner()==a.r.id
            and call("ENTITY::IS_ENTITY_DEAD","h->b",a.driver)==false and not env.vehicle() then
            local ok,x,y,z=Nav.player_coords()
            local b=a.booth
            if ok and (x-b[1])^2+(y-b[2])^2<4^2 and math.abs(z-b[3])<2 then
                local o=a.entry
                H.teleport_entity(a.driver,o[1],o[2],o[3],o[4])
            end
        end
        call("STREAMING::REMOVE_ANIM_DICT","u32->",dict)
        vise.log("TC Booth | released "..a.club.id)
    end
    local function prepare(a,x,y,z)
        check(handsFree(a.driver) and env.standing(a.driver),"Free your hands and stand still")
        check(call("STREAMING::DOES_ANIM_DICT_EXIST","u32->b",dict)==true,"Private dance unavailable")
        a.entry={x,y,z,call("ENTITY::GET_ENTITY_HEADING","h->f32",a.driver)}
        a.privateSetup=true;a.waiting=true;a.wait=0;a.label="RESERVING BOOTH"
        call("STREAMING::REQUEST_ANIM_DICT","u32->",dict)
        local b=seats[a.club.id][1]
        call("STREAMING::REQUEST_COLLISION_AT_COORD","v3->",b[1],b[2],b[3])
    end
    local function reserve(a,dt,x,y,z)
        if not a.booth then
            local o=a.entry
            check((x-o[1])^2+(y-o[2])^2<4 and math.abs(z-o[3])<1,"Stay near the host")
            if a.wait<.5 or not call("STREAMING::HAS_ANIM_DICT_LOADED","u32->b",dict) then return end
            for _,b in ipairs(seats[a.club.id]) do
                if available(b) then a.booth=b;break end
            end
            local b=a.booth
            if not b then
                if a.wait>3 then
                    api.leaveBooth(a);a.waiting=nil;a.label="ENTER PRIVATE ROOM"
                    say("Booths busy / Try again shortly")
                end
                return
            end
            local u,v,w=mark(b)
            a.origin={"Booth",u,v,w}
            a.label="MEETING CLIENT"
        end
        local o=a.entry
        check((x-o[1])^2+(y-o[2])^2<4 and math.abs(z-o[3])<1,"Stay near the host")
        if not a.person or not a.person.sent then
            local b=a.booth
            check(env.nearby({b[1],b[2],b[3]+.57},1,.58)==0,"Seat just taken")
        end
        if not api.nightPerson(a,dt) then return end
        local h,b=a.person.h,a.booth
        check(ours(a.person) and call("ENTITY::IS_ENTITY_DEAD","h->b",h)==false,"No client")
        if not a.placed then
            call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY","h,h,b->",h,a.driver,true)
            check(env.scene.teleport_entity(h,b[1],b[2],b[3]+.94,b[4]),"Seat unavailable")
            call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,true)
            a.placed=a.wait
            return
        end
        if roomKey(h)~=b[5] then check(a.wait-a.placed<1.3,"Wrong client room");return end
        local u,v,w=mark(b)
        check(env.nearby({u,v,w},1,.55)==0,"Floor is occupied")
        return true
    end
    local function startPair(a)
        local b,h=a.booth,a.person.h
        local x,y,z=mark(b)
        call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY","h,h,b->",h,a.driver,true)
        check(env.scene.teleport_entity(a.driver,x,y,z,(b[4]+math.pi)%(2*math.pi)),"Position unavailable")
        a.entered=true;a.started=true;api.roomCut=.55
        playRole(h,patron,23500)
        playRole(a.driver,performer,23500)
        a.cam=frame(env.scene,b)
        vise.log("TC Booth | pair "..a.club.id.." seat="..b[1].." camera="..tostring(a.cam))
    end
    local function inSync(m)
        local a=m.a
        local h=a.person.h
        local left,x=readRole(a.driver,performer)
        local right,y=readRole(h,patron)
        if not left or not right or not x or not y then return false end
        local delta=math.abs(x-y)
        local diff=math.min(delta,1-delta)
        if not m.sample or m.t>m.sample then
            m.sample=m.t+4
            vise.log(string.format("TC Booth | %s phase %.3f %.3f diff %.3f",a.club.id,x,y,diff))
        end
        return diff<.09 and roomKey(h)==a.booth[5] and atBooth(a)
    end
    local function insideClub(a,x,y,z)
        if a.entered then return atBooth(a) end
        local d=a.dest
        if (x-d[2])^2+(y-d[3])^2>19^2 or math.abs(z-d[4])>2.8 then return false end
        local room=call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",a.driver)
        return room and room~=0 and room==call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",d[2],d[3],d[4])
    end
    local function finishNight(a,hits)
        check(authorized(a),"Booking expired")
        local r,c=a.r,a.club
        valid(r)
        local amount=a.base+earnedTips(a,hits)
        check(Bank.valid(r.total+amount),"Record full")
        local raw=table.concat({"s1",r.n+1,r.total+amount,r.perfect+(hits==a.count and 1 or 0)},",")
        completeJob(a,amount,raw,(c.name or c.site[1]).." / "..a.mode,function()
            vise.log("TC Night | paid "..c.id.." "..a.mode.." hits="..hits.." total="..amount)
            local msg=(c.name or c.site[1]).." / BuckMe +"..env.cash(amount)
            if a.mode=="stage" and hits>=9 and math.random(1,100)<=requestChance(hits) then
                offer={c=c,id=r.id,left=120,extra=c.privateTip}
                msg=msg.." / Private request in Work > After hours (2 min)"
                vise.log("TC Night | private request "..c.id)
            end
            say(msg)
        end)
    end
    local function liveGuest(a)
        local n=a.person
        if not n or not ours(n) or call("ENTITY::IS_ENTITY_DEAD","h->b",n.h)~=false then return false end
        local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",n.h,true)
        local ok,u,v,w=Nav.player_coords()
        return ok and x and (x-u)^2+(y-v)^2<4.5^2 and math.abs(z-w)<1.6
            and call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",n.h)==call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",a.driver)
    end
    function api.nightTarget(a,x,y,z)
        if a.night~="dance" or not authorized(a) or not insideClub(a,x,y,z) then return end
        if a.waiting then return end
        return "work",0,a.dest,a.label
    end
    local function perform(a)
        local p=a.driver
        check(handsFree(p) and call("TASK::PED_HAS_USE_SCENARIO_TASK","h->b",p)==false,"Free your hands and stand still")
        clearRoute()
        local anim=a.club.anim
        local m={game=true,dance=true,job={anim=anim},ped=p,where=a.dest,id=a.r.id,held=true,
            title=a.club.site[1],t=0,score=0,beat=1,count=a.count,interval=a.club.interval,
            due=3.2,requested=true,renew=0,bonus=0,a=a,feedback="Get ready"}
        a.onSite=true;panel=m
        if a.booth then m.requested=false;startPair(a)
        else call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",p,anim,35000,true,0,0,false) end
        guardPrompt(m)
        vise.log("TC Night | set "..a.club.id.." "..a.mode)
    end
    function api.nightInteract(a)
        valid(a.r)
        check(authorized(a) and a.night=="dance" and not panel and not a.waiting,"Booking unavailable")
        if a.mode=="stage" then perform(a);return end
        local ok,x,y,z=Nav.player_coords()
        check(ok and insideClub(a,x,y,z),"Enter the club")
        prepare(a,x,y,z)
    end
    function api.beat(m,input,paused)
        local a=m.a
        if paused or input==1 or not authorized(a) or ((not a.booth or m.t>.55) and (not atStop(m.where,m.id) or (a.booth and not liveGuest(a)))) then
            stop();say("Set ended / No pay");return
        end
        if m.t>=m.renew then guardPrompt(m) end
        if a.booth and a.person and a.person.h then call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY","h,h,b->",a.person.h,a.driver,true) end
        if m.t>=2 and (not m.check or m.t>=m.check) then
            m.check=m.t+.4
            local on=if a.booth then inSync(m) else call("PED::IS_PED_USING_SCENARIO_HASH","h,u32->b",m.ped,m.job.anim)==true
            if on then
                if not m.playing then vise.log("TC Night | dance confirmed "..a.club.id) end
                m.playing=true;m.last=m.t
            elseif m.t-(m.last or 1.9)>1.1 then stop();say("Performance interrupted / Try again");return end
        end
        if m.t>m.due+.24 then
            if not m.pressed then m.feedback="Miss" end
            m.beat+=1;m.due+=m.interval;m.pressed=false
            if m.beat>m.count then
                if m.score*2<m.count or not m.playing then stop();say("Set missed / Hit at least half the cues");return end
                if a.booth and not inSync(m) then stop();say("Booking interrupted");return end
                finishNight(a,m.score)
                return
            end
        end
        if input==4 and not m.pressed and m.t>=m.due-m.interval*.52 then
            m.pressed=true
            if math.abs(m.t-m.due)<=.24 and m.playing then
                m.score+=1;local prev=m.bonus;m.bonus=earnedTips(a,m.score)
                m.feedback=m.bonus>prev and "Hit +"..env.cash(m.bonus-prev) or "Hit"
            else m.feedback="Early" end
        end
    end
    function api.drawDance(ui,m)
        local w,h=ui.viewport_size()
        local x,y=math.floor(w*.045),math.floor(h*.19)
        local function bar(t,l,b,d,r,g,f) ui.draw_rect(x+l,y+t,b,d,r,g,f,.95,4) end
        local function line(t,l,s) ui.draw_text(x+l,y+t,s,.98,.94,.94,1) end
        bar(0,0,350,157,.075,.046,.11)
        line(12,16,m.title.."  /  "..(m.a.mode=="private" and "Private dance" or m.a.club.style))
        line(42,16,"Beat "..m.beat.."/"..m.count.."     Hits "..m.score.."     Pay "..env.cash(m.a.base+m.bonus))
        local span=m.interval*.55
        local a=math.clamp((m.t-m.due)/span,-1,1)
        local size=155*.24/span
        bar(76,20,310,13,.25,.17,.32)
        bar(76,175-size,2*size,13,.22,.78,.61)
        bar(70,173+155*a,4,25,1,.95,.91)
        line(100,16,m.feedback)
        line(126,16,"A / Enter in green           B / Quit")
    end
    -- The runtime can reject entity blips. Bind the coordinate marker and
    -- screen label to the same verified mission handle. Never search again.
    local function positionMarker(a)
        local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",a.marked,true)
        check(type(x)=="number" and type(y)=="number" and type(z)=="number","Missing contact position")
        if a.point and (x-a.mx)^2+(y-a.my)^2+(z-a.mz)^2<.25 then return end
        if not a.point or not tracker:set_blip_coords(a.point,x,y,z) then
            if a.point then clearRoute() end
            a.point=tracker:add_coord_blip(x,y,z)
            check(a.point,"Cannot identify target")
        end
        a.mx,a.my,a.mz=x,y,z
    end
    local bx,by=buffer.create(4),buffer.create(4)
    local function rivalLabel(ui,a,w,h)
        local n=a.person
        if not n or n.h~=a.marked or not ours(n) then return end
        local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",n.h,true)
        if not z or not call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD","v3,buf,buf->b",x,y,z+1.28,bx,by) then return end
        local u,v=buffer.readf32(bx,0),buffer.readf32(by,0)
        if u>0 and u<1 and v>0 and v<1 then
            local l,t=math.floor(u*w),math.floor(v*h)
            ui.draw_rect(l-42,t-23,84,23,.42,.045,.08,.94,5)
            ui.draw_text(l-33,t-20,a.club.name,1,.96,.89,1)
            ui.draw_rect(l-3,t,6,6,1,.24,.22,1,2)
        end
    end
    function api.nightTick(a,dt)
        if offer then
            offer.left-=dt
            offer.check=(offer.check or 0)-dt
            if offer.left<=0 then offer=nil
            elseif offer.check<=0 then
                offer.check=.2
                if not isRole("dance") or not free() or Bank.owner()~=offer.id then offer=nil end
            end
        end
        if not a or not a.night then return end
        a.clock+=dt
        if not authorized(a) or a.clock>900 then stop();say("Booking closed");return end
        if panel then return end
        local ok,x,y,z=Nav.player_coords()
        if not ok then return end
        local c=a.club
        if a.night=="dance" then
            if not a.waiting then return end
            a.wait+=dt
            if a.wait>12 then stop();say("Booking timed out / Try again");return end
            if reserve(a,dt,x,y,z) then
                a.waiting=nil;perform(a)
            end
            return
        end
        local d=a.dest
        local dist=(d[2]-x)^2+(d[3]-y)^2
        if not a.marked then
            if not a.origin and (dist>32^2 or math.abs(z-d[4])>6) then return end
            a.origin=d;a.wait=(a.wait or 0)+dt
            if a.wait>15 then stop();say("Contact unavailable / No contract fee");return end
            if not api.nightPerson(a,dt) then return end
            local h=a.person.h
            check(call("ENTITY::IS_ENTITY_DEAD","h->b",h)==false,"Contract unavailable")
            clearRoute()
            a.marked=h
            if not tracker:add_entity_blip(h) then positionMarker(a) end
            a.label="MARKED RIVAL"
            say(c.name.." / Only the marked rival counts")
            vise.log("TC Night | marked "..c.id..(a.point and " coordinate" or " entity"))
            return
        end
        local n=a.person
        if n.h~=a.marked or not ours(n) or dist>160^2 then stop();say("Contract lost");return end
        if call("ENTITY::IS_ENTITY_DEAD","h->b",a.marked)==true then
            local by=call("PED::GET_PED_SOURCE_OF_DEATH","h->h",a.marked)
            if by~=a.driver then stop();say("Contract void / No player credit");return end
            finishNight(a,0)
        elseif a.point then positionMarker(a) end
    end
    function api.nightMenu(a)
        local list={{a.club.name or a.dest[1],nil,a.label},
            {"Payment",nil,rate(a.club,a.mode,a.base)}}
        if not a.marked then table.insert(list,{"Resume GPS",function() if active==a then routeTo() end end,a.dest[1]}) end
        table.insert(list,{"Cancel booking",function()
            page({{"Back",function() end},{"End without pay",function()
                if active==a then stop();say("Booking cancelled") end
            end}},"After hours")
        end})
        table.insert(list,{"Back",function() end})
        page(list,"After hours")
    end
    function api.nightHUD(ui,a)
        if panel then return end
        local w,h=ui.viewport_size()
        if a.marked then rivalLabel(ui,a,w,h) end
        local x,y=math.floor(w*.045),math.floor(h*.17)
        ui.draw_rect(x,y,330,88,.075,.046,.11,.95,8)
        ui.draw_text(x+15,y+12,a.dest[1].." / "..(a.mode=="stage" and rate(a.club,a.mode,a.base) or env.cash(a.base)),1,.8,.69,1)
        ui.draw_text(x+15,y+36,a.label,1,1,1,1)
        ui.draw_text(x+15,y+60,a.mode=="private" and "On foot inside / Private booking" or a.night=="dance" and "On foot inside / Choose open floor" or
            (a.marked and "Only the marked rival counts" or "Enter the marked area"),.67,.89,.86,1)
    end
    end
    -- Phase time is observed only while a job is active. Avoid native calls,
    -- clock reads and storage on the frame path. Credit the completed job only.
    local function measure(a,dt)
        if dt<=0 or dt>1 then return end
        if panel and panel.onCall then
            a.waitTime=(a.waitTime or 0)+dt
        elseif panel or a.exchange or a.fix or (a.night=="contract" and a.person) then
            a.serviceTime=(a.serviceTime or 0)+dt
        elseif (a.ryde and a.phase~="pickup" and a.phase~="trip")
            or (a.night and a.waiting) or (a.job and not a.job.legs and a.onSite) then
            a.waitTime=(a.waitTime or 0)+dt
        else
            a.travelTime=(a.travelTime or 0)+dt
        end
    end
    function api.tick(dt)
        if api.roomCut then api.roomCut-=dt;if api.roomCut<=0 then api.roomCut=nil end end
        businessTick(dt)
        local ok,msg=pcall(staffTick,dt)
        if not ok and not api.staffWarned then api.staffWarned=true;vise.log("TC Staff | "..tostring(msg)) end
        api.fieldClock=(api.fieldClock or 0)+dt
        if api.fieldClock>=.2 then
            local n=api.fieldClock;api.fieldClock=0
            local ok,why=pcall(api.fieldUpdate,active and active.job and free() and Bank.owner()==active.r.id and active or nil,n)
            if not ok and not api.fieldWarning then vise.log("TC Field | error "..tostring(why));api.fieldWarning=true end
        end
        if not active or not active.night then api.nightTick(nil,dt) end
        if not active then return end
        tracker:tick()
        flow:tick(dt)
        local a=active
        if a.payout then
            a.elapsed+=dt
            if a.elapsed>=.2 then
                a.elapsed=0
                local ok,why=pcall(releasePayout,a)
                if not ok then stop();say(tostring(why)) end
            end
            return
        end
        measure(a,dt)
        a.elapsed+=dt
        if a.night then
            if a.elapsed>=.18 then
                local pass,msg=pcall(api.nightTick,a,a.elapsed);a.elapsed=0
                if not pass then stop();say("After hours / "..tostring(msg)) end
            end
            return
        end
        if a.ryde then
            if a.elapsed>=.19 then
                local delta=a.elapsed;a.elapsed=0
                local pass,why=pcall(rideTick,a,delta)
                if not pass then stop();say("RydeMe / "..tostring(why)) end
            end
            return
        end
        if a.waitSave then
            a.waitSave+=dt
            if a.waitSave>30 or not flow:is_running() or env.ped()~=a.finished.ped or
                Bank.owner()~=a.r.id or not free() or env.native("ENTITY::IS_ENTITY_DEAD","h->b",env.ped())~=false then
                stop();say("Shift interrupted / no payment");return
            end
            if a.elapsed<.2 then return end
            a.elapsed=0
            local ok,err=pcall(function() valid(a.r);payTicket(a.finished) end)
            if not ok then stop();say(tostring(err)) end
            return
        end
        if a.complete and a.exchange and flow:is_running() and free() and Bank.owner()==a.r.id then
            a.complete=nil
            local ok,err=pcall(function()
                valid(a.r)
                if a.step==3 then payTicket(a.finished) else travel(a.finished) end
            end)
            if not ok then stop();say(tostring(err)) end
            return
        end
        if a.elapsed<.4 then return end
        a.elapsed=0
        local p=env.ped()
        if not flow:is_running() or not p or Bank.owner()~=a.r.id or not free()
            or env.native("ENTITY::IS_ENTITY_DEAD","h->b",p)~=false then
            stop()
            say("Shift ended. No payment.")
        end
    end
    function api.target(x,y,z)
        local a=active
        if a and a.payout then return end
        if a and a.night then return api.nightTarget(a,x,y,z) end
        if a and a.ryde then return end
        if not a then
            if shop and not panel then
                for k,worker in pairs(cast) do
                    if (x-worker.point[2])^2+(y-worker.point[3])^2<1.35^2 and math.abs(z-worker.point[4])<1.1
                        and ours(worker) and free() and Bank.owner()==operator
                        and env.native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",env.ped())==worker.room then
                        return "work",shop,worker.point,"CHECK IN / "..worker.name
                    end
                end
            elseif panel and panel.worker then
                local worker=panel.worker
                if cast[worker.k]==worker and (x-worker.point[2])^2+(y-worker.point[3])^2<1.8^2 and math.abs(z-worker.point[4])<1.1
                    and ours(worker) and env.native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",env.ped())==worker.room then
                    return "work",shop,worker.point,worker.name
                end
                return
            end
            for i,t in ipairs(tracks) do
                if inside(t,x,y,z) and free() then return "work",i,t.desk,t.company.." / COUNTER" end
            end
            return
        end
        if not flow:is_running() or (a.indoor and not inside(a.r.track,x,y,z)) then return end
        if a.waitSave or a.exchange or (a.fix and a.fix.time) then return end
        if a.receipt then
            local t=a.receipt
            if (x-t[2])^2+(y-t[3])^2<=(a.lift and 1.9 or 1.65)^2 and math.abs(z-t[4])<1.6 then return "work",0,t,a.label end
            return
        end
        a.zone:update(x,y,z)
        if a.zone:is_inside() then return "work",0,a.dest,a.label end
    end
    local function advance(where)
        local a=active
        check(a and flow:is_running() and a.dest==where,"Shift changed")
        local ok,x,y,z=Nav.player_coords()
        check(ok and api.target(x,y,z) and env.standing(env.ped()),"Approach the stop on foot")
        local r=read(a.r.id,a.r.i)
        check(r.n==a.r.n and r.fee==a.r.fee,"Shift record changed")
        valid(r)
        if a.step<#a.route-2 then
            a.step+=1
            if not flow:transition("visit") or not flow:is_running() then
                stop();error("Route interrupted. Restart shift.",0)
            end
            return
        end
        -- Merge payroll checkpoints written during the shift.
        env.refresh()
        valid(r)
        Bank.ready()
        -- Persist eligible time against the matching pre-handoff inventory.
        -- Re-read before changing stock or wages so an immediate story save
        -- cannot drop the remainder of the last payroll interval.
        if owner==r.id and source[r.i]==r.raw and (carried[r.i] or 0)>=1 then
            accrue(r.id,r.i,0,true)
            r=read(r.id,r.i)
            valid(r)
        end
        local nextRecord=table.clone(r)
        if a.freight then
            if a.invoice then
                if not canDispatch(r) or r.stock>a.r.stock or r.safe<a.r.safe then
                    stop();error("Supply order changed. Recheck stock.",0)
                end
                nextRecord.safe-=a.invoice
                nextRecord.n+=1
                nextRecord.total+=a.wage
                nextRecord.stock+=BATCH
                -- Retire the route before the single signed payment. The same
                -- pending work record covers the safe, wage and stock together.
                active=nil
                flow:complete(a.wage)
                settle(nextRecord,a.wage,r.track.company.." / supply",a)
                say("Received 12 / Safe -"..env.cash(a.invoice).." / Pay +"..env.cash(a.wage)..". Save your game.")
                return
            end
            check(r.fee>0 and r.eta==0 and r.stock+BATCH<=capacity(r),"No space for delivery")
            nextRecord.stock+=BATCH
            settle(nextRecord,a.wage,r.track.company.." / pickup",a)
            flow:complete(0)
            active=nil
            say("Received "..BATCH.." / BuckMe -"..env.cash(-a.wage)..". Save your game.")
            return
        end
        nextRecord.n+=1
        nextRecord.total+=a.wage
        settle(nextRecord,a.wage,a.route[1],a)
        flow:complete(a.wage)
        active=nil
        say("BuckMe +"..env.cash(a.wage).." / "..r.track.job.." #"..nextRecord.n..". Save your game.")
    end

    -- Inventory IDs verified on the paired story save. Other profiles get
    -- a generic shared-wallet notice. Never infer ownership from cash.
    local function partnerShop(r)
        local other=r.id==-1073741822 and -1073741821 or r.id==-1073741821 and -1073741822
        if not other then return nil end
        local ok,record=pcall(read,other,r.i)
        if not ok then return "Partner record needs review" end
        if record.fee>0 then return "Partner already owns this shop" end
    end
    local function counter(i)
        env.refresh()
        local id=Bank.account
        check(id,"BuckMe unavailable")
        -- Flush pre-order trading time so it cannot accelerate a new delivery.
        if owner==id and carried[i] then accrue(id,i,0,true) end
        local r=read(id,i)
        local t=r.track
        local desk=t.desk
        valid(r)
        check(atStop(desk,id),"Go inside the shop")
        local choices,actions={},{}
        local function add(title,fn)
            table.insert(choices,{text=title,enabled=fn~=nil})
            actions[#choices]=fn
        end
        local function confirm(label,delta,edit,notice)
            valid(r)
            check(env.balance()+delta>=0,"Insufficient BuckMe funds")
            menu(desk,id,{"Cancel",label},function(j)
                if j~=2 then return end
                check(atStop(desk,id) and not active,"Return to the counter")
                valid(r)
                if r.fee==0 then
                    check(partnerShop(r)==notice,"Partner record changed. Reopen counter.")
                end
                local changed=table.clone(r)
                edit(changed)
                check(changed.collected<=2147483647,"Ledger limit")
                local label=changed.fee~=r.fee and "Purchase" or changed.staff~=r.staff and "Hire"
                    or changed.eta~=r.eta and "Shipment" or delta>0 and "Collection"
                    or changed.vault~=r.vault and "Safe" or changed.gear~=r.gear and "Equipment" or "Storage"
                settle(changed,delta,t.company.." / "..label)
                say(t.company.." / "..(delta>0 and "+" or "-")..env.cash(math.abs(delta))..". Save your game.")
            end)
            if r.fee==0 then panel.tip=notice or "Shared cash / separate ownership" end
        end
        add(t.company)
        add("Clock in / "..env.cash(pay(r,t.routes[1])),function() begin(r,1) end)
        if r.fee==0 then
            local notice=partnerShop(r)
            if notice then add(notice) end
            if r.n<REQUIRED then add("Buy after "..REQUIRED.." shifts ("..r.n.." done)")
            else
                add("Buy / "..env.cash(t.cost),function()
                    confirm("Pay "..env.cash(t.cost)..(notice and " / separate shop" or " / final sale"),-t.cost,function(c) c.fee=t.cost;c.stock=BATCH end,notice)
                end)
            end
        else
            local net,gross,wages=payroll(r)
            for k,h in ipairs(t.crew) do
                if k<=r.staff then add(h[1]..(shop==i and cast[k] and " / in store" or " / hired"))
                elseif k==r.staff+1 then
                    add("Hire "..h[1].." / "..env.cash(h[2]),function()
                        confirm("Pay "..env.cash(h[2]).." / hire "..h[1],-h[2],function(c) c.staff=k end)
                    end)
                end
            end
            add("Sales "..env.cash(gross).." / wages "..env.cash(wages))
            add("After wages "..env.cash(net).." / before stock")
            add("Safe "..env.cash(r.safe).." / "..env.cash(ceiling(r)))
            if needsCollection(r) then add("Sales paused / need "..env.cash(net).." free") end
            if r.safe>0 then add("Collect profit",function()
                confirm("Deposit "..env.cash(r.safe).." to BuckMe",r.safe,function(c)
                    c.collected+=c.safe;c.safe=0
                end)
            end) end
        end
        if r.fee>0 then
            local u=supplies[i]
            local function sub(rows,ops)
                table.insert(rows,"Back to counter")
                menu(desk,id,rows,function(j)
                    if ops[j] then ops[j]() else counter(i) end
                end,#rows)
            end
            add("Inventory / "..r.stock.."/"..capacity(r).." / "..status(r),function()
                local rows={
                    {text=u.goods.."   "..r.stock.." / "..capacity(r),enabled=false},
                    {text="Used per cycle: "..r.staff.." / "..status(r),enabled=false},
                    {text="Supplier / "..shops[u.supplier][1],enabled=false}}
                local ops={}
                if r.eta>0 then
                    table.insert(rows,{text="Prepaid / 12 due in "..r.eta.."s",enabled=false})
                elseif capacity(r)-r.stock<BATCH then
                    table.insert(rows,{text="Need 12 free spaces",enabled=false})
                else
                    local price=(u.unit+u.carrier)*BATCH
                    table.insert(rows,"Order 12 / "..env.cash(price).." / 90s")
                    ops[#rows]=function()
                        confirm("Prepay "..env.cash(price).." / delivery",-price,function(c)
                            c.eta=ETA
                        end)
                    end
                    table.insert(rows,"Pick up 12 / "..env.cash(u.unit*BATCH).." on return")
                    ops[#rows]=function() begin(r,0,true) end
                    if canDispatch(r) then
                        local wage,bill=supplierQuote(r)
                        table.insert(rows,"Supply shift / earn "..env.cash(wage))
                        ops[#rows]=function()
                            menu(desk,id,{"Cancel","Safe pays "..env.cash(bill).." incl. "..env.cash(wage).." pay"},function(j)
                                if j==2 then begin(r,0,"dispatch") end
                            end)
                        end
                    end
                end
                sub(rows,ops)
            end)
            add("Business upgrades",function()
                local rows,ops={},{}
                local upgrades={{"space",u.shelf,"48 stock"},{"gear",u.gear,"+25% net"},{"vault","Larger safe",env.cash(t.cap*2)}}
                for n,entry in ipairs(upgrades) do
                    local field,title,perk=entry[1],entry[2],entry[3]
                    local fee=u.fees[n]
                    local available=r[field]==0
                    rows[n]={text=title.." / "..perk.." / "..(available and env.cash(fee) or "Installed"),enabled=available}
                    if available then
                        ops[n]=function()
                            confirm(title.." / pay "..env.cash(fee),-fee,function(c) c[field]=1 end)
                        end
                    end
                end
                sub(rows,ops)
            end)
        end
        add("Leave",function() end)
        menu(desk,id,choices,function(j) if actions[j] then actions[j]() end end,2)
    end
    local meals={"Vegan wrap","Garden salad","Rice bowl"}
    local parts={"Receipt kit","Power kit","Reader kit"}
    local faults={"Receipt jam","No power","Card error"}
    local fixes={"Reload paper","Reconnect lead","Swap reader"}
    function api.interact(where)
        if not active then
            for k,worker in pairs(cast) do
                if worker.point==where then
                    check(ours(worker) and atStop(where,operator),"Approach your employee")
                    local r=read(operator,shop)
                    check(k<=r.staff,"Roster changed")
                    local u=supplies[shop]
                    local lines={
                        {text=r.track.company.." / "..status(r),enabled=false},
                        {text=u.goods.." / "..r.stock.." on hand",enabled=false},
                        {text=r.eta>0 and ("Delivery due in "..r.eta.."s") or ("Stock for "..math.floor(r.stock/r.staff).." cycles"),enabled=false},
                        {text="Next batch / "..env.cash(payroll(r)).." after wages",enabled=false},
                        {text="Safe / "..env.cash(r.safe),enabled=false},
                        "Finish check-in"}
                    if status(r)~="Trading" then lines[4].text=needsCollection(r) and "Collect from the safe" or "Order supplies at the counter" end
                    menu(where,r.id,lines,function() end,#lines)
                    panel.worker=worker;panel.tip="Manage the business at the counter"
                    return
                end
            end
            for i,t in ipairs(tracks) do if where==t.desk then counter(i);return end end
            return
        end
        local a=active
        check((a.receipt or a.dest)==where and atStop(where,a.r.id),"Approach on foot")
        if a.night then api.nightInteract(a);return end
        if a.finished then
            local ok,err=pcall(valid,a.r)
            if not ok then stop();say(tostring(err));return end
            if api.exchange(a) then return end
            if a.step==3 then payTicket(a.finished) else travel(a.finished) end
            return
        end
        if a.job then openTicket(a);return end
        if a.freight then
            local loading=a.step==1
            local action=loading and ("Load "..BATCH.." / "..a.route[1]) or ("Receive "..BATCH.." / pay "..env.cash(-a.wage))
            if a.invoice and not loading then action="Receive 12 / safe pays "..env.cash(a.invoice) end
            menu(where,a.r.id,{"Cancel",action},function(j)
                if j==2 and active==a then advance(where) end
            end)
            return
        end
        local picking=a.step==1
        local food=a.r.i==1
        local number=1+((a.r.n+math.max(0,a.step-2))%3)
        local options,task
        if food then
            local ticket=21+a.r.n%67
            if picking then
                task="Ticket "..ticket.." / "..meals[number]
                options=meals
            else
                local receipt=ticket+a.step-2
                task="Customer ticket "..receipt
                options={"Bag "..(receipt-1),"Bag "..receipt,"Bag "..(receipt+1)}
                number=2
            end
        else
            task=faults[number].." / "..(picking and "pick part" or "repair")
            options=picking and parts or fixes
        end
        local items={{text=task,enabled=false}}
        local correct
        for j=1,3 do
            local k=1+(j+a.r.n+2*a.step)%3
            if k==number then correct=j+1 end
            table.insert(items,options[k])
        end
        menu(where,a.r.id,items,function(j)
            if j~=correct then say("Check the ticket and try again.");return end
            check(a==active and atStop(where,a.r.id),"Shift interrupted")
            advance(where)
        end,2)
    end
    local function business(r)
        local t=r.track
        local function forecast(count)
            local projected=table.clone(r)
            projected.staff=count
            local p=api.performance(projected)
            return env.cash(math.floor(60*p.order/p.seconds+.5)).."/min"
        end
        local opts={{"Route to counter",function()
            local d=t.front
            check(Nav.set_waypoint(d[1],d[2],d[3]),"GPS unavailable")
            say(t.desk[1].." / Go inside to manage work.")
        end,t.desk[1].." / Belville"}}
        if r.fee>0 then
            local net,gross,wages=payroll(r)
            table.insert(opts,{"Owner contract",function() api.preview(r,3) end,t.routes[3][1].." / "..env.cash(pay(r,t.routes[3]))})
            table.insert(opts,{"Safe / "..env.cash(r.safe).." of "..env.cash(ceiling(r)),nil,needsCollection(r) and "Paused / collect at counter" or "Collect inside / "..env.cash(r.collected).." collected"})
            table.insert(opts,{"After wages / "..env.cash(net),nil,"Per 3 min before supplies"})
            if env.performance then
                table.insert(opts,{"Operating costs",function() env.performance(r,api.performance(r)) end,"Supply costs and idle time"})
            end
            local u=supplies[r.i]
            table.insert(opts,{u.goods.." / "..r.stock.." of "..capacity(r),nil,
                status(r).." / "..(r.eta>0 and ("12 due in "..r.eta.."s") or ("Uses "..r.staff.." per cycle"))})
            local driver,bill=supplierQuote(r)
            local tip=r.staff==0 and "Hire staff first" or r.eta>0 and "Order in transit" or r.stock>BATCH and "Available at 12 stock or less" or r.safe<bill and "Need "..env.cash(bill).." in safe" or "Counter / Inventory / Safe -"..env.cash(bill)
            table.insert(opts,{"Supply shift / "..env.cash(driver),nil,tip})
            table.insert(opts,{"Upgrades / "..(r.space+r.gear+r.vault).." of 3",nil,"Restock and upgrade at counter"})
            for k,h in ipairs(t.crew) do
                table.insert(opts,{h[1],nil,k<=r.staff and "Hired / "..env.cash(h[4]).." wages" or
                    ("Hire "..env.cash(h[2]).." / "..forecast(k).." total")})
            end
        else
            local notice=partnerShop(r)
            if notice then table.insert(opts,{"Shared BuckMe balance",nil,notice}) end
            table.insert(opts,{"Purchase / "..env.cash(t.cost),nil,r.n<REQUIRED and ("Complete "..REQUIRED.." shifts / "..r.n.." done") or (notice and "Full price / separate shop" or "Buy inside / final sale")})
            table.insert(opts,{"Owner pay",nil,"+"..env.cash(t.bonus).." per shift and an extra route"})
            table.insert(opts,{"First hire / "..env.cash(t.crew[1][2]),nil,forecast(1).." net with prepaid stock"})
            table.insert(opts,{"Opening stock",nil,"12 units included / hire inside"})
            if env.goalRow then table.insert(opts,env.goalRow("biz_"..r.i)) end
        end
        table.insert(opts,{"Back",function() end})
        page(opts,t.company)
    end
    function api.goalBusiness(id,i)
        if not tracks[i] then return end
        local r=overview(id,i)
        if not r then return end
        return {name=r.track.company,price=r.track.cost,owned=r.fee>0,
            note=r.n<REQUIRED and (REQUIRED-r.n)..(r.n==REQUIRED-1 and " shift left" or " shifts left") or "Buy at counter",
            open=function() business(read(id,i)) end}
    end
    -- Snapshot only on page entry. Never run ledger scans in the draw callback.
    function api.moneySummary(id)
        check(id and id==Bank.account,"Account changed")
        local m={total=0,safe=0,fees=0,groups={},shops={},unavailable={},missing=0}
        local function add(category,label,r)
            local g=m.groups[#m.groups]
            if not g or g.name~=category then
                g={name=category,items={},total=0,missing=0}
                table.insert(m.groups,g)
            end
            if not r then
                m.missing+=1
                g.missing+=1
                table.insert(g.items,{label,nil,"Record needs review"})
                return
            end
            g.total+=r.total
            m.total+=r.total
            table.insert(g.items,{label,nil,env.cash(r.total)..(r.n and " / "..r.n.." completed" or " collected")})
        end
        for i,t in ipairs(tracks) do
            local r=overview(id,i)
            add("Career routes",t.job,r)
            if not r then table.insert(m.unavailable,t.company)
            elseif r.fee>0 then
                m.safe+=r.safe
                m.fees+=r.fee
                table.insert(m.shops,r)
            end
        end
        for _,job in ipairs(shifts) do add("Local shifts",job.name,history(id,job)) end
        api.driverIncome(id,add)
        api.nightIncome(id,add)
        for _,r in ipairs(m.shops) do add("Safe collections",r.track.company,{total=r.collected}) end
        return m
    end
    function api.preview(r,j)
        local route=r.track.routes[j]
        local opts={{"Start shift / "..env.cash(pay(r,route)),function() begin(r,j) end,"Use the prompts on foot"}}
        for k=3,#route do
            table.insert(opts,{shops[route[k]][1],nil,(k-2).." / "..r.track.actions[k-2]})
        end
        table.insert(opts,{"Back",function() end})
        page(opts,route[1])
    end
    local function jobs(r)
        local grade,bonus,nextGrade=tier(r.n)
        local opts={}
        for i,route in ipairs(r.track.routes) do
            if i<3 or r.fee>0 then
                table.insert(opts,{route[1],function() api.preview(r,i) end,
                    env.cash(pay(r,route)).." / "..(#route-2).." stops"..(i==3 and " / Owner" or "")})
            end
        end
        table.insert(opts,{grade.." / +"..env.cash(bonus),nil,nextGrade.." / "..r.n.." complete"})
        table.insert(opts,{"Career income",nil,env.cash(r.total).." earned"})
        table.insert(opts,{r.track.company,function() business(r) end,r.fee>0 and "Owned" or "Business opportunity"})
        table.insert(opts,{"Back",function() end})
        page(opts,r.track.job)
    end
    function api.businessList(id)
        check(id and id==Bank.account,"Account changed")
        local companies={}
        for i,t in ipairs(tracks) do
            local r=overview(id,i)
            if not r then table.insert(companies,{t.company,nil,"Record needs review"})
            else table.insert(companies,{t.company,function() business(r) end,
                r.fee>0 and "Owned" or (env.cash(t.cost).." / "..(r.n>=REQUIRED and "Eligible" or r.n.." of "..REQUIRED.." shifts"))}) end
        end
        table.insert(companies,{"Back",function() end})
        page(companies,"Businesses")
    end
    function api.open()
        if active and active.payout then api.ryde();return end
        if active and active.night then api.nightMenu(active);return end
        if active and active.ryde then api.ryde();return end
        local id=Bank.account
        if active then
            local a=active
            local list={{"Resume GPS",routeTo,(a.receipt or a.dest)[1]},
                {a.label,nil,"On foot / stop "..a.step.." of "..(a.job and 3 or #a.route-2)},
                {a.route[1],nil,a.invoice and ("Safe -"..env.cash(a.invoice).." / Earn "..env.cash(a.wage)) or a.freight and ("Due at shop "..env.cash(-a.wage)) or ("Pay on completion "..env.cash(a.wage))},
                {a.freight and "Cancel pickup" or "Cancel shift",function()
                    page({{"Back",function() end},{a.freight and "Abandon load" or "End without pay",function() stop();say("Route cancelled") end}},a.freight and "Cancel pickup?" or "Cancel shift?")
                end,a.freight and "No charge" or "No partial pay"}}
            if a.job and a.job.legs then
                table.insert(list,{"Company vehicle",function() check(active==a,"Shift ended");api.vehiclePage(a) end,"Optional / No rental fee"})
            end
            if a.event then
                table.insert(list,{a.event.title.." / "..env.cash(a.event.value),nil,a.extra and "Earned / paid at clock-out" or ("Ticket "..a.event.step..(a.event.rush and " / Clean in 20s" or " / Clean + follow-up"))})
            end
            local role=a.job and a.job.id or (a.r.i==1 and "courier" or "tech")
            table.insert(list,{"Work locker",function() check(active==a and not a.finished,"Finish the handoff first");env.locker(page,id,role) end,"Uniform for this job"})
            page(list,"On duty")
            return
        end
        check(id,"BuckMe unavailable. Try in free roam.")
        local list={}
        for i,t in ipairs(tracks) do
            local r=overview(id,i)
            if not r then table.insert(list,{t.job,nil,t.company.." / Record needs review"})
            else
                local grade=tier(r.n)
                table.insert(list,{t.job,function() jobs(r) end,grade.." / "..r.n..(r.n==1 and " shift / " or " shifts / ")..env.cash(r.total).." earned"})
            end
        end
        table.insert(list,{"Businesses",function() api.businessList(id) end,"Run your own service"})
        table.insert(list,{"Local shifts",function() listings(id) end,"Paid work / Three tickets per shift"})
        table.insert(list,{"Field shifts",function() fieldBoard(id) end,"Three stops in your county / Earn raises"})
        table.insert(list,{"RydeMe",api.ryde,"Drive passengers for fares and tips"})
        table.insert(list,{"Back",function() end})
        table.insert(list,#list,{"Work locker",function() env.locker(page,id) end,"Save a uniform or change back"})
        local row=api.nightRow(id)
        if row then table.insert(list,#list,row) end
        if env.money then table.insert(list,#list,{"Money",env.money,"Income, safes and savings goal"}) end
        page(list,"Careers")
    end
    function api.uniformRole()
        if active and active.payout then return end
        if active and active.night then
            if active.onSite then return "dance",active.r.id,active end
            return
        end
        if active and not active.ryde then
            if active.freight then return end
            if active.job then
                if active.onSite then return active.job.id,active.r.id,active end
                return
            end
            return active.r.i==1 and "courier" or "tech",active.r.id,active
        end
        if duty then return "ryde",duty.id,duty end
    end
    return api
end
return Work
