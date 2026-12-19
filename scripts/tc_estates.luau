-- tcat's AIO Properties + Motors + Work | VISE 0.6 | Story 1.0.2.1
-- Open from the in-game phone. No global keyboard or controller shortcuts.
-- One ledger per VISE installation. BuckMe bank for new orders. Temporary owner door requests only. Wardrobe can equip saved looks. No forced story saves.
local phoneName="Leonida Local"
local Nav=require("world_nav")
local Phone=require("phone_app")
local Veh=require("vehicle_helpers")
local Helpers=require("vise_helpers")
local UI=require("game_ui")
local cars=require("tc_showroom")
local N=vise.native
-- District coordinates from map_properties, not native deed IDs.
-- label, x, y, z, price, parking slots
local sites={
 {"Sunrise Motel",-974.4,-929.4,2.1,12000,2},
 {"Ocean Beach - Sunlite",1912.3,420.8,2.2,18000,2},
 {"Port Gellhorn - Easy Inn",-6124,4368,15.2,9000,2},
 {"Watson Bay - Plaza Island",-5129,-3143.7,1.7,10000,2},
 {"Capri - Sweetbay Inn",-6817.3,132.2,10.4,11000,2},
 {"Pegassi Residences",-14,-935.1,2.7,65000,6},
 {"Starfish Island Garage",735.9,577.2,2.9,24000,4},
 {"Leaf Links Garage",562.7,2865,2.9,22000,4},
 {"Hamlet Garage",-460.2,-2738.7,2.9,14000,3},
 {"Vespucci Island Garage",614.6,1168.2,2,20000,4},
 {"Waning Sands Garage",812.8,3507,5.6,18000,3},
 {"Catalan Island Garage",298,1278.7,1.4,23000,4},
-- Stable deed numbers. Outdoor GPS and indoor samples from VISE route runs.
-- Only live-verified entrance keys are eligible for temporary access.
 {"10th Ave Apartment",-1001.9,1070.3,6.0,5500,0,roomPoint={-999.3,1070.3,6.0},doors={{"0x40b48587b3137644",-1000.501,1070.228,6.012}}},
 {"9th Ave House",-779.1,1470.2,3.9,17500,2,roomPoint={-777.2,1471.9,3.9},doors={{"0xf3e8f40ddd459755",-777.828,1470.683,3.896}}},
 {"Capri Mansion",-6661.1,-263.9,5.7,98000,3,roomPoint={-6659.7,-262.1,5.6},doors={{"0x40e6500e46dcabe2",-6659.514,-263.448,5.571},{"0xbd6d0756f5094ce1",-6661.095,-262.227,5.571}}},
 {"Star Island Mansion",594.4,378.5,4.7,148000,7,roomPoint={592.1,377.2,4.7},doors={{"0xfa3329dcaa69e715",592.802,378.709,4.723},{"0x7f6b1ebd52355dce",593.771,376.96,4.723}}},
 {"Leaf Links Mansion",539.5,2220.6,4.5,86000,5,roomPoint={539.7,2218.0,4.5},doors={{"0x5d929fa9a0b251f5",539.061,2219.271,4.5},{"0x3c7aebe084eddf4b",540.139,2219.336,4.5}}},
 {"Belville House",-1443.2,2986.9,15.1,28000,2,roomPoint={-1443.5,2991.8,15.2},doors={{"0x32ab4442aa99d356",-1443.289,2988.357,15.1}}},
 {"Lake Bonner House",-14.9,3507.2,3.6,52000,2,roomPoint={-12.0,3509.1,3.6},doors={{"0xed1e28819967019c",-13.679,3508.0,3.6}}},
 {"Salton House",-1355.4,-728.6,3.7,22000,2,roomPoint={-1353.0,-732.0,3.7},doors={{"0xb7f44fc0431a550e",-1354.903,-729.925,3.692}}},
 {"Hamlet Cottage",-2667.8,-3225.7,6.8,9750,1,roomPoint={-2666.9,-3226.5,7.0},doors={{"0x8c9c6604345e428f",-2667.525,-3226.891,7.002}}},
 {"Lake Tallaloko Cabin",-1958.6,7047.1,44.7,25000,3,roomPoint={-1957.2,7044.5,44.7},doors={{"0x06f6f66092d80c42",-1958.462,7045.705,44.7},{"0x42c808d1a4924da9",-1957.505,7046.205,44.7}}},
 {"Watson Lake House",-4578.4,-2939.1,6.2,42000,5,roomPoint={-4581.0,-2934.6,6.2},doors={{"0x7959a58df8257165",-4579.13,-2937.836,6.2}}},
 {"Kelly County House",-2584.6,4245.8,23.2,36000,2,roomPoint={-2582.5,4244.9,23.2},doors={{"0x08134dac18100bbc",-2583.258,4245.225,23.2}}},
 {"Southside House",-1875.4,-2074.6,5.7,15000,2,roomPoint={-1873.6,-2073.2,5.8},doors={{"0x987c336badc8f29f",-1874.268,-2073.86,5.779},{"0x88ad393149ae2622",-1874.249,-2073.623,5.78}}},
 -- Append only. The numeric site IDs are part of the save format.
 {"Belville Parking",-1316.18,2878.97,11.25,1500,1,permit=true,
    sign={"Parking permit",-1316.18,2878.97,11.25},doors={}},
}
-- The tested exterior approach doubles as the walk-up purchase point.
for _,s in ipairs(sites) do
    if s.roomPoint then s.sign={"Front entrance",s[2],s[3],s[4]} end
end
-- The Leaf Links drive starts at the outer gate. Its front door is 68 m
-- farther south. A gate can swing but never authorizes an interior crossing.
sites[17].sign={"Driveway",537.49,2288.22,4.26}
table.insert(sites[17].doors,{"0x12157e7c51ad399b",537.49,2287.1,4.26})
table.insert(sites[17].doors,{"0xf0151182d851f5fd",537.49,2287.1,4.26})
-- Keep the deed centers and parking limits stable. Aim the approach at the
-- open part of each doorway. Hamlet's assisted exit goes farther onto the porch.
sites[18].approach={"Front entrance",-1444.1,2986.9,15.1}
sites[21].approach={"Front entrance",-2668.8,-3226.8,7.0}
sites[18].sign=sites[18].approach
sites[21].sign=sites[21].approach
sites[21].porch={"Porch",-2668.13,-3224.27,6.65}
local classes,catalog,byName={},{},{}
for _,c in ipairs(cars) do
    if not catalog[c[3]] then table.insert(classes,c[3]);catalog[c[3]]={} end
    table.insert(catalog[c[3]],c)
    byName[c[1]]=c
end
local function native(...)
    local ok,x,y,z=pcall(N.call,...)
    if ok then return x,y,z end
    return nil
end
local function say(s)
    vise.log("TC Estate | "..s)
    pcall(UI.hint,phoneName,s,4)
end
local function check(ok,msg)
    if not ok then error(msg,0) end
end
local function distance(x,y,z,s)
    return math.sqrt((x-s[2])^2+(y-s[3])^2+(z-s[4])^2)
end
local function location()
    local ok,x,y,z=Nav.player_coords()
    check(ok,"Wait until your character is in free roam.")
    return x,y,z
end
local function near(site)
    local x,y,z=location()
    return distance(x,y,z,sites[site])<=(sites[site].permit and 25 or 100) and math.abs(z-sites[site][4])<(sites[site].permit and 3 or 14)
end
local function cash(n) return "$"..tostring(n) end
local function finite(v) return type(v)=="number" and math.abs(v)<20000 end
local function num(s)
    local v=tonumber(s)
    check(finite(v),"Invalid location in ledger")
    return v
end
local storageKey="estate_v1"
local saved,homes,garage,balance
-- Read old player markers around either end of the Leaf Links drive.
-- Saving a new marker still requires a nearby player and clear ground.
local function validMarker(s,b)
    local limit=s.permit and 26 or (s.roomPoint and 105 or 101)
    if math.abs(b[3]-s[4])>=(s.permit and 4 or s.roomPoint and 16 or 15) then return false end
    if distance(b[1],b[2],b[3],s)<=limit then return true end
    return s==sites[17] and distance(b[1],b[2],b[3],s.sign)<=limit
end
local function ledger(h,g)
    local slots={}
    for i,bay in pairs(h) do
        local s=sites[i]
        check(s,"Unknown property")
        slots[i]=s[6]
        if #bay>0 then
            check(#bay==4 and validMarker(s,bay) and math.abs(bay[4])<=7,"Invalid bay")
        end
    end
    for model,i in pairs(g) do
        check(byName[model] and slots[i] and slots[i]>0,"No free space")
        slots[i]-=1
    end
    return slots
end
-- BuckMe bank dollars. Inventory pathset quantities can differ from spendable
-- balances. Use the same VISE endpoint for quotes, writes and readback.
local Bank={receipts={},account=nil,age=0}
function Bank.valid(n)
    return type(n)=="number" and n%1==0 and n>=0 and n<=2147483647
end
function Bank.owner()
    local p=Helpers.player_ped()
    if not p then return end
    local id=native("INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED","h->i32",p)
    if type(id)=="number" and id%1==0 and id~=0 and id~=-1 and id>=-2147483648 and id<=2147483647 then return id end
end
function Bank.change(delta)
    local b=native("VISE::_ADD_CASH","u32,i64->i64",0x545AA73A,delta)
    if Bank.valid(b) then return b end
    return nil
end
function Bank.quote()
    local id=Bank.owner()
    if id then
        local b=Bank.change(0)
        if b then return id,b end
    end
    return nil,0
end
function Bank.ready()
    check(Bank.account,"BuckMe unavailable")
    check(native("MISC::_IS_SAVE_IN_PROGRESS","->b")==false
        and native("VISE::_IS_MISSION_ACTIVE","->b")==false
        and native("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")==false
        and native("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")==false,"Try again in free roam")
    local id,b=Bank.quote()
    check(id==Bank.account and b==balance,"BuckMe changed. Review again.")
end
local function decode(raw)
    local h,g,paid={},{},{}
    if raw~=nil and raw~="" then
        check(type(raw)=="string","Unreadable ledger")
        check(raw:sub(1,8)~="pending|","Payment pending review. Keep save and garage together.")
        local lines=string.split(raw,";")
        check(lines[1]=="v1" or lines[1]=="v2","Unknown ledger version")
        for k=2,#lines do
            local v=string.split(lines[k],",")
            if v[1]=="R" and lines[1]=="v2" and #v==4 then
                local key,owner,amount=v[2],tonumber(v[3]),tonumber(v[4])
                local site=key:match("^site_(%d+)$")
                local car=key:match("^car_([%w_]+)$")
                check((site and h[tonumber(site)] and key=="site_"..tonumber(site)) or (car and g[car]),"Receipt without asset")
                check(owner and owner%1==0 and owner>=-2147483648 and owner<=2147483647 and owner~=0 and owner~=-1,"Invalid buyer")
                check(not paid[key] and Bank.valid(amount) and amount>0,"Bad purchase receipt")
                paid[key]={owner=owner,amount=amount}
            else
                local i=num(v[2])
                if v[1]=="H" and (#v==2 or #v==6) and not h[i] then
                    h[i]={}
                    for j=3,#v do table.insert(h[i],num(v[j])) end
                elseif v[1]=="C" and #v==3 and not g[v[3]] then
                    g[v[3]]=i
                else error("Corrupt ledger - no edits",0) end
            end
        end
    end
    ledger(h,g)
    return h,g,paid
end
local function refresh()
    local raw=vise.storage.get(storageKey)
    if not homes or saved~=raw then
        local h,g,paid=decode(raw)
        saved,homes,garage,Bank.receipts=raw,h,g,paid
    end
    Bank.account,balance=Bank.quote()
    Bank.age=0
end
function Bank.write(key,value)
    return vise.storage.set(key,value)==true and vise.storage.get(key)==value
end
-- Post-settlement only. This optional, bounded log is never used to replay
-- payments or infer ownership. The primary record is the recovery authority.
do
    local function decodeLog(raw)
        if raw==nil or raw=="" then return {} end
        if type(raw)~="string" or #raw>4096 then return end
        local a=string.split(raw,"|")
        if a[1]~="j1" or #a>33 then return end
        local out={}
        for i=2,#a do
            local v=string.split(a[i],",")
            if #v~=8 or #v[1]<1 or #v[1]>50 then return end
            for j=2,8 do
                local n=tonumber(v[j])
                if not n or not Bank.valid(j==2 and math.abs(n) or n) then return end
                v[j]=n
            end
            if v[8]>1 or not Bank.valid(v[3]-v[2]) then return end
            table.insert(out,{label=v[1],delta=v[2],after=v[3],bill=v[4],travel=v[5],service=v[6],wait=v[7],shift=v[8]==1})
        end
        return out
    end
    function Bank.activity(id)
        return decodeLog(vise.storage.get("journal1_"..id))
    end
    local function append(id,label,delta,after,a)
        local k="journal1_"..id
        local raw=vise.storage.get(k)
        if not decodeLog(raw) then return false end
        local rows=string.split(raw or "","|")
        rows[1]="j1"
        local function time(n) return math.floor((n or 0)*10+.5) end
        local name=label:gsub("[,|%c]"," "):sub(1,50)
        table.insert(rows,2,table.concat({name,delta,after,a and a.invoice or 0,
            time(a and a.travelTime),time(a and a.serviceTime),time(a and a.waitTime),a and delta>=0 and 1 or 0},","))
        if #rows>33 then table.remove(rows) end
        local nextLog=table.concat(rows,"|")
        return #nextLog<=4096 and vise.storage.get(k)==raw and Bank.write(k,nextLog)
    end
    function Bank.note(id,label,delta,after,a)
        if not label then return end
        local ok,saved=pcall(append,id,label,delta,after,a)
        if not ok or not saved then
            Bank.logGap=id
            vise.log("TC Money | History incomplete. Leave settled payments unchanged.")
        end
    end
end
function Bank.settle(raw,delta,key,priorRecord,label,a)
    check(vise.storage.get(key)==priorRecord,"Ledger changed - reopen")
    if delta==0 then
        check(Bank.write(key,raw),"Could not verify saved garage")
        if a then Bank.note(Bank.account,label,0,balance,a) end
        return
    end
    Bank.ready()
    local after=balance+delta
    check(after>=0,"Insufficient BuckMe funds")
    check(Bank.valid(after),"Bank limit exceeded")
    -- The story save and VISE file cannot be written atomically. Record both
    -- snapshots before the one signed transfer. Never replay an uncertain call.
    local pending=table.concat({"pending",Bank.account,balance,after,priorRecord or "",raw},"|")
    check(Bank.write(key,pending),"Unable to reserve purchase")
    local id,b=Bank.quote()
    if id~=Bank.account or b~=balance then
        if vise.storage.get(key)==pending then Bank.write(key,priorRecord or "") end
        error("BuckMe changed. Review again.",0)
    end
    local observed=Bank.change(delta)
    id,b=Bank.quote()
    check(observed==after and b==after and id==Bank.account and vise.storage.get(key)==pending
        and Bank.write(key,raw),"Payment needs review. Do not retry.")
    Bank.note(id,label,delta,after,a)
end
-- One shared collection. A receipt authorizes only the original inventory.
-- Keep this check in commit as well, including after a character switch.
function Bank.returnRow(opts,key,label,fn,detail)
    local r=Bank.receipts[key]
    if r and r.owner~=Bank.account then
        table.insert(opts,{"Shared access",nil,"Only the buyer can return this"})
    else
        table.insert(opts,{label,fn,detail})
    end
end
function Bank.refund(key)
    local r=Bank.receipts[key]
    return r and r.amount or 0
end
local function commit(edit)
    local h,g,paid=decode(saved)
    edit(h,g)
    ledger(h,g)
    local delta,changed,item=0,false,nil
    local rows={"v2"}
    local function record(key,old,new,price)
        if (old~=nil)~=(new~=nil) then
            check(not changed,"One order at a time")
            changed=true
            local site=key:match("^site_(%d+)$")
            item=(new and "Buy " or "Return ")..(site and sites[tonumber(site)][1] or byName[key:sub(5)][2])
            if new then
                check(Bank.account and Bank.valid(price) and price>0,"BuckMe unavailable")
                delta=-price
                paid[key]={owner=Bank.account,amount=price}
            elseif paid[key] then
                check(paid[key].owner==Bank.account,"Return from original account only")
                delta=paid[key].amount
                paid[key]=nil
            end
        end
        local r=paid[key]
        if r then table.insert(rows,table.concat({"R",key,r.owner,r.amount},",")) end
    end
    for i=1,#sites do
        local a=h[i]
        if a then
            local line="H,"..i
            if a[1] then line..=string.format(",%.3f,%.3f,%.3f,%.5f",a[1],a[2],a[3],a[4]) end
            table.insert(rows,line)
        end
        record("site_"..i,homes[i],a,sites[i][5])
    end
    for _,c in ipairs(cars) do
        local m=c[1]
        if garage[m] and not g[m] then Bank.requireReleasedCar(m) end
        if g[m] then table.insert(rows,"C,"..g[m]..","..m) end
        record("car_"..m,garage[m],g[m],c[4])
    end
    local raw=table.concat(rows,";")
    decode(raw)
    Bank.settle(raw,delta,storageKey,saved,item)
    for model,i in pairs(garage) do
        if g[model]~=i and vise.storage.get("park1_"..i)==model then vise.storage.set("park1_"..i,"") end
    end
    refresh()
    say(delta==0 and "Collection saved" or ("BuckMe "..(delta<0 and "paid " or "refunded ")..cash(math.abs(delta))..". Save your game."))
end
local function buySite(i)
    check(not homes[i],"Already registered")
    commit(function(h) h[i]={} end)
end
local function releaseSite(i)
    for _,n in pairs(garage) do check(n~=i,"Move or return the cars first") end
    Bank.requireExit(i)
    commit(function(h) h[i]=nil end)
end
local function assign(model,i)
    check(homes[i] and byName[model],"Select an owned property")
    check(garage[model]~=i,"Already parked here")
    commit(function(_,g) g[model]=i end)
end
local function route(i)
    local s=sites[i]
    local b=homes[i]
    local ok
    if b and b[1] then ok=Nav.set_waypoint(b[1],b[2],b[3])
    else local dest=s.approach or s.porch or s;ok=Nav.set_waypoint(dest[2],dest[3],dest[4]) end
    say(ok and ("GPS: "..s[1]) or "GPS unavailable")
end
local function service(i)
    check(homes[i] and not sites[i].permit and near(i),"Park at your property first")
    local v=Veh.current_vehicle()
    check(v,"Sit in a stopped vehicle")
    local ok,speed=Veh.get_speed_mps(v)
    check(ok and speed<0.5,"Stop the vehicle first")
    check(Veh.repair(v,true,false),"Vehicle service failed")
    say("Vehicle serviced")
end
-- All entity queries use a short-lived item set in the same script tick.
-- A streaming change can invalidate an item between enumeration and lookup.
-- VISE receives a signed index. Never forward a missing / -1 item to MISC.
local function itemIndex(set,j)
    local k=native("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","i32,i32->i32",j,set)
    check(type(k)=="number" and k>=0 and k<2147483648,"Nearby objects are changing")
    return k
end
local function nearby(bay,kind,radius,want,snapshot)
    local set=native("ITEMSETS::CREATE_ITEMSET","b->i32",true)
    check(set and set>=0,"No item set")
    local ok,count,found=pcall(function()
        check(native("ITEMSETS::IS_ITEMSET_VALID","i32->b",set),"Item set unavailable")
        local n=native("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",bay[1],bay[2],bay[3],radius,set,kind)
        check(n and n>=0,"Cannot check parking space")
        if want then
            for j=0,math.min(n,24)-1 do
                local idx=itemIndex(set,j)
                local handle=idx and native("MISC::_GET_VEHICLE_FROM_INDEXED_ITEM","i32->h",idx)
                local model=handle and N.handle_valid(handle) and native("ENTITY::GET_ENTITY_MODEL","h->u64",handle)
                if snapshot then
                    check(type(model)=="string" and model~="","Nearby traffic is changing")
                    snapshot[handle]=true
                end
                if model and string.lower(tostring(model))==want then return n,handle end
            end
        end
        return n,nil
    end)
    native("ITEMSETS::DESTROY_ITEMSET","i32->",set)
    if not ok then error(count,0) end
    return count,found
end
local function setBay(i)
    check(homes[i] and near(i),sites[i].permit and "Use the Belville lot within 25 m" or "Stand within 100 m of the property")
    check(not Veh.current_vehicle(),"Exit your vehicle first")
    local ped=Helpers.player_ped()
    local x,y,z=location()
    local yaw=ped and native("ENTITY::GET_ENTITY_HEADING","h->f32",ped)
    check(finite(yaw),"Missing heading")
    local ground,ok=Nav.resolve_ground_z(x,y,z,z)
    check(ok and math.abs(ground-z)<2,"Use flat outdoor pavement")
    if sites[i].permit or sites[i].roomPoint then
        check(native("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",x,y,z)==0,"Mark a space outside")
        check(nearby({x,y,z},2,4)==0,"Vehicle nearby. Mark a clear space.")
    end
    commit(function(h) h[i]={x,y,ground,yaw} end)
end
local function freeBay(b)
    local x,y,z=location()
    local d=math.sqrt((x-b[1])^2+(y-b[2])^2)
    check(d>=6 and d<=40 and math.abs(z-b[3])<5,"Stand 6 to 40 m from your parking spot")
    check(not Veh.current_vehicle(),"Delivery requires you to be on foot")
    check(nearby(b,2,4)==0 and nearby(b,1,3)==0,"Parking spot blocked")
end
local delivery,live,hold=nil,{},{}
local function exists(h,hash)
    return h and N.handle_valid(h) and native("ENTITY::DOES_ENTITY_EXIST","h->b",h) and string.lower(tostring(native("ENTITY::GET_ENTITY_MODEL","h->u64",h)))==hash
end
local function finish(msg)
    if delivery then
        native("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",delivery.hash)
        delivery=nil
    end
    say(msg)
end
local function safeParking(i,model,reserved)
    local p=Helpers.player_ped()
    return homes and homes[i] and garage[model]==i and vise.storage.get(storageKey)==saved
        and (not reserved or vise.storage.get("park1_"..i)==model) and p and not Veh.current_vehicle()
        and native("MISC::_IS_SAVE_IN_PROGRESS","->b")==false
        and native("VISE::_IS_MISSION_ACTIVE","->b")==false
        and native("PED::IS_PED_ON_FOOT","h->b",p)==true
        and native("ENTITY::IS_ENTITY_DEAD","h->b",p)==false
        and native("CAMERA::IS_SCREEN_FADED_IN","->b")==true
        and native("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",p)==0
        and native("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")==false
        and native("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")==false
end
local function checkDuplicate(b,hash)
    local snapshot={}
    local n,h=nearby(b,2,60,hash,snapshot)
    check(n<24 and not h,"Matching car nearby or busy area")
    return snapshot
end
-- Catalog IDs are permanent keys in the garage, photos and reservations.
local spawnNames={dominatorbu="dominatorbuggy",swampblaster="swamp",transient="willard"}
local function vehicleHash(model)
    return string.lower(Helpers.model_hash64(spawnNames[model] or model))
end
-- Guard the final ledger edit, including returns from an already-open review.
-- Do not despawn anything or infer ownership from a nearby model.
function Bank.requireReleasedCar(model)
    check(not delivery or delivery.model~=model,"Wait for delivery to finish")
    check(not hold[model],"Delivery unconfirmed. Restart the game before retrying.")
    local h=live[model]
    if not h then return end
    check(N.handle_valid(h),"Could not verify the delivered car")
    local present=native("ENTITY::DOES_ENTITY_EXIST","h->b",h)
    if present==false then return end
    local current=present and native("ENTITY::GET_ENTITY_MODEL","h->u64",h)
    check(type(current)=="string" and current~="","Could not verify that the car has despawned")
    check(string.lower(current)~=vehicleHash(model),"Wait for the delivered car to despawn")
end
local function checkSpawn(d)
    check(d.ped==Helpers.player_ped() and safeParking(d.site,d.model,d.reserved)
        and homes[d.site]==d.marker,"Delivery cancelled. Check your garage and free roam.")
    local b=d.bay
    freeBay(b)
    check(native("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",b[1],b[2],b[3]+.8)==0,"Parking requires an outdoor bay")
    return checkDuplicate(b,d.hash)
end
local function dispatch(model,overrideBay,site)
    check(not delivery,"Wait for the current delivery")
    local i=site or garage[model]
    local b=overrideBay or homes[i]
    check(b and b[1],"Set an outdoor parking spot first")
    local hash=vehicleHash(model)
    Bank.requireReleasedCar(model)
    local d={bay=b,model=model,hash=hash,t=0,retry=0,site=i,reserved=site~=nil,
        ped=Helpers.player_ped(),marker=homes[i]}
    checkSpawn(d)
    check(native("STREAMING::IS_MODEL_A_VEHICLE","u64->b",hash),"Model not available on this build")
    check(pcall(N.call,"STREAMING::REQUEST_MODEL","u64->",hash),"Could not request model")
    delivery=d
    say("Delivery requested: "..byName[model][2])
end
local function process(dt)
    local d=delivery
    d.t+=dt
    if d.t>12 then
        finish(d.sent and "Delivery unconfirmed. Check the bay." or "Loading timed out. Try again.")
        return
    end
    if d.t<d.retry then return end
    d.retry=d.t+0.25
    if d.sent then
        -- The native queues creation without returning a handle. Require a
        -- new, isolated mission vehicle centered on the just-cleared bay.
        local b=d.bay
        local count,car=nearby(b,2,3,d.hash)
        if count==1 and car and not d.before[car] and exists(car,d.hash)
            and native("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",car)==true then
            local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",car,true)
            if not (finite(x) and finite(y) and finite(z) and (x-b[1])^2+(y-b[2])^2<1 and math.abs(z-b[3])<2) then return end
            live[d.model]=car
            hold[d.model]=nil
            finish("Delivered: "..byName[d.model][2])
        end
    elseif native("STREAMING::HAS_MODEL_LOADED","u64->b",d.hash) then
        local b=d.bay
        local ok,before=pcall(checkSpawn,d)
        if not ok then finish(tostring(before));return end
        local val=native("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",d.hash,b[1],b[2],b[3]+0.5,b[4])
        if val==1 then
            hold[d.model]=true
            d.before=before
            d.sent=true
            d.t,d.retry=0,0.25
        elseif val==nil then
            -- A failed native read cannot prove whether the request reached the game.
            hold[d.model]=true
            finish("Delivery unconfirmed. Check the bay.")
        elseif val~=0 then finish("Delivery declined. Car kept in collection.") end
    elseif d.ped~=Helpers.player_ped() or not safeParking(d.site,d.model,d.reserved) then
        finish("Delivery cancelled. Check your garage and free roam.")
    end
end

-- The map marks a foyer and an apartment shell, not a safe spawn point.
-- Require a matching streamed interior, stable floor and clearance.
local lift
local foyer=sites[6]
local tower={"Pegassi",0.5,-943.6,183.3}
local function atTower(x,y,z)
    return math.abs(z-tower[4])<12 and distance(x,y,z,tower)<48
end
local function lobby(x,y,z)
    return math.abs(z-foyer[4])<5 and distance(x,y,z,foyer)<24
end
local function endLift(msg)
    if lift and lift.streaming then Helpers.load_scene_stop() end
    if lift and lift.pin then native("INTERIOR::UNPIN_INTERIOR","i32->",lift.pin) end
    lift=nil
    if msg then say(msg) end
end
local function standing(p)
    return p and p==Helpers.player_ped() and not Veh.current_vehicle()
        and native("PED::IS_PED_ON_FOOT","h->b",p)==true
        and native("ENTITY::IS_ENTITY_DEAD","h->b",p)==false
        and native("ENTITY::IS_ENTITY_IN_AIR","h->b",p)==false
        and native("CAMERA::IS_SCREEN_FADED_IN","->b")==true
end
-- Check the same free-roam conditions before a trip and after streaming.
-- A failed landing may leave the player airborne, so test footing separately.
local function liftContext(p,ledger)
    return p and p==Helpers.player_ped() and not Veh.current_vehicle()
        and homes and homes[6] and ledger and ledger==saved and vise.storage.get(storageKey)==ledger
        and native("ENTITY::IS_ENTITY_DEAD","h->b",p)==false
        and native("VISE::_IS_MISSION_ACTIVE","->b")==false
        and native("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",p)==0
        and native("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")==false
        and native("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")==false
        and native("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")==true
        and native("CAMERA::IS_SCREEN_FADED_IN","->b")==true
end
local function startLift(down)
    local x,y,z=location()
    local p=Helpers.player_ped()
    check(homes[6] and not delivery and not lift,"Elevator unavailable")
    check(standing(p) and liftContext(p,saved),"Stand on foot in free roam")
    check((down and atTower(x,y,z)) or (not down and lobby(x,y,z)),"Use at the Pegassi lobby or apartment")
    local goal=tower
    if down then
        local a=string.split(vise.storage.get("pegassi_lobby") or "",",")
        check(#a==3 and lobby(num(a[1]),num(a[2]),num(a[3])),"Missing lobby return point")
        goal={"Lobby",num(a[1]),num(a[2]),num(a[3])}
    end
    if not down then
        local gz,exact=Nav.resolve_ground_z(x,y,z,z,{probe_offsets={1,0},fallback_heights={},use_approx_fallback=false})
        check(exact and math.abs(gz-z)<1.5,"Stand on solid ground at the entrance")
    end
    check(native("STREAMING::IS_LOAD_SCENE_ACTIVE","->b")==false,"Wait for streaming to finish")
    check(native("MISC::_IS_SAVE_IN_PROGRESS","->b")==false,"Wait for save to finish")
    lift={ped=p,ledger=saved,from={"Origin",x,y,z},goal=goal,down=down,t=0,retry=0}
    lift.streaming=Helpers.load_scene_start_sphere(goal[2],goal[3],goal[4],28,0)
    vise.log("TC Estate | Pegassi "..(down and "down" or "up").." stream="..tostring(lift.streaming))
    say("Checking elevator landing. Stand still.")
end
local function interiorAt(x,y,z)
    return native("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",x,y,z)
end
-- Main-level probe seeds, not spawn locations. Start near the vertical
-- projection of the foyer, then sweep the mapped penthouse floor.
local seeds={
    {-13.8,-935.0},{-10.0,-936.2},{-12.4,-933.6},{-8.5,-932.8},
    {-7.5,-938.6},{-6.0,-934.0},{-3.5,-938.0},{-3.0,-942.5},
    {0.5,-943.6},{2.0,-938.0},{-8.0,-943.5},{-15.0,-934.0}
}
local function exactFloor(x,y,z)
    local f,hit=Nav.resolve_ground_z(x,y,z,z,{probe_offsets={1.3,0.4},fallback_heights={},
        request_collision=false,use_approx_fallback=false})
    if hit and finite(f) and math.abs(f-z)<=1.5 then return f end
end
local function empty(l,x,y,z,r)
    return native("MISC::IS_POSITION_OCCUPIED","v3,f32,b,b,b,b,b,h,b->b",x,y,z,r,true,true,true,true,false,l.ped,false)==false
end
local function footprint(l,x,y,f)
    if math.abs(f-183.37)>0.75 or interiorAt(x,y,f+1)~=l.pin then return false end
    for _,delta in ipairs({{0.55,0},{-0.55,0},{0,0.55},{0,-0.55}}) do
        local a,b=x+delta[1],y+delta[2]
        local h=exactFloor(a,b,f)
        if not h or math.abs(h-f)>0.15 or interiorAt(a,b,h+1)~=l.pin then return false end
    end
    return true
end
local function candidate(l,x,y,z)
    local f=exactFloor(x,y,z)
    if not f then return nil,"floor unverified" end
    if not l.down and not footprint(l,x,y,f) then return nil,"uneven or outside apartment" end
    if not empty(l,x,y,f+0.62,0.45) or not empty(l,x,y,f+1.48,0.41) then return nil,"landing blocked" end
    return {"Landing",x,y,f+0.95}
end
local function landing(l)
    local g=l.goal
    local x,y,z=g[2],g[3],g[4]
    native("STREAMING::REQUEST_COLLISION_AT_COORD","v3->",x,y,z)
    if l.down then
        local dst,why=candidate(l,x,y,z)
        l.reason=why
        return dst
    end
    if not l.pin then
        local id=interiorAt(x,y,z+0.8)
        if not id or id<=0 or not native("INTERIOR::IS_VALID_INTERIOR","i32->b",id) then
            l.reason="no interior at apartment";return
        end
        if not pcall(N.call,"INTERIOR::PIN_INTERIOR_IN_MEMORY","i32->",id) then l.reason="pin unavailable";return end
        l.pin=id
    end
    if not native("INTERIOR::IS_INTERIOR_READY","i32->b",l.pin) then l.reason="interior not ready";return end
    l.attempt=(l.attempt or 0)+1
    local index=(l.attempt-1)%#seeds+1
    local seed=seeds[index]
    x,y,z=seed[1],seed[2],183.37
    native("STREAMING::REQUEST_COLLISION_AT_COORD","v3->",x,y,z)
    local out=buffer.create(32)
    local found=native("PATH::GET_SAFE_COORD_FOR_PED","v3,b,buf,i32->b",x,y,z+0.85,true,out,0)
    local why="no local navigation point"
    if found then
        for _,stride in ipairs({8,4}) do
            local a,b,c=buffer.readf32(out,0),buffer.readf32(out,stride),buffer.readf32(out,stride*2)
            if finite(a) and finite(b) and finite(c) and (a-x)^2+(b-y)^2<16 and math.abs(c-z)<1.8 then
                local dst,err=candidate(l,a,b,c)
                if dst then l.source="navigation";return dst end
                why=err
            end
        end
    end
    -- Some interiors return street-level pedestrian nodes. In a second pass,
    -- require an exact, stable interior floor on two ticks instead of using that node.
    if l.attempt>#seeds then
        local dst,err=candidate(l,x,y,z)
        if dst then
            if l.stable and l.stable.index==index and math.abs(l.stable.z-dst[4])<0.05 then
                l.source="verified footprint";return dst
            end
            l.stable={index=index,z=dst[4]}
            l.attempt-=1
            l.reason="confirming floor"
            return
        end
        l.stable=nil
        why=err
    end
    l.reason=why
    if l.attempt<=2 or index==#seeds then
        vise.log(string.format("TC Estate | probe %d pin=%s seed %.1f %.1f raw %.2f %.2f %.2f %.2f %.2f / %s",
            l.attempt,tostring(l.pin),x,y,buffer.readf32(out,0),buffer.readf32(out,4),buffer.readf32(out,8),
            buffer.readf32(out,12),buffer.readf32(out,16),why))
    end
end
local function returnToOrigin(l)
    if liftContext(l.ped,l.ledger) and native("MISC::_IS_SAVE_IN_PROGRESS","->b")==false then
        return Helpers.teleport_entity(l.ped,l.from[2],l.from[3],l.from[4])
    end
    return false
end
local function stepLift(dt)
    local l=lift
    l.t+=dt
    if not liftContext(l.ped,l.ledger) then endLift("Elevator cancelled");return end
    local x,y,z=location()
    if l.to then
        local good=distance(x,y,z,l.to)<2.5 and standing(l.ped)
            and (l.down or native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",l.ped)==l.pin)
        if good and l.t>=0.8 then endLift(l.down and "Back at Pegassi lobby" or "Welcome home");return end
        if l.t>2 or z<l.to[4]-2.5 then
            endLift(returnToOrigin(l) and "Landing failed. Returning." or "Landing failed. Check position.")
        end
        return
    end
    if distance(x,y,z,l.from)>1.5 or not standing(l.ped) then endLift("Elevator cancelled");return end
    if l.t>8 then endLift("No move: "..(l.reason or "landing unavailable"));return end
    if l.t<l.retry then return end
    l.retry=l.t+0.16
    local dst=landing(l)
    if not dst then return end
    if not liftContext(l.ped,l.ledger) or not standing(l.ped) then endLift("Elevator cancelled");return end
    if native("MISC::_IS_SAVE_IN_PROGRESS","->b")~=false then l.reason="save in progress";return end
    if not l.down then
        local mark=string.format("%.4f,%.4f,%.4f",l.from[2],l.from[3],l.from[4])
        check(vise.storage.set("pegassi_lobby",mark)~=false and vise.storage.get("pegassi_lobby")==mark,"Return point not saved")
    end
    vise.log(string.format("TC Estate | checked landing %.2f %.2f %.2f / %s",dst[2],dst[3],dst[4],l.source or "lobby"))
    check(Helpers.teleport_entity(l.ped,dst[2],dst[3],dst[4]),"Elevator unavailable")
    l.to=dst;l.t=0
end

-- One native interaction at a time. The handset is never an access key.
local Prompt=require("prompt_helpers")
local interaction,review
local scanIn,quiet=0,0
local function clearInteraction()
    if interaction then
        if not Prompt.remove(interaction.id) then return false end
        interaction=nil
    end
    return true
end
local function eligible(p)
    return standing(p)
        and native("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")==false
        and native("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")==false
        and native("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")==true
end
local FloorList=require("list_menu_helpers")
local selector
local function dismissFloors()
    if selector then
        selector=nil
        FloorList.close()
        quiet=0.7
    end
end
local function openFloors(down,p)
    check(not selector and not FloorList.is_open(),"Close the other menu first")
    local ok,why=FloorList.open({
        {text=down and "Apartment (current)" or "My apartment",enabled=not down},
        {text=down and "Lobby" or "Lobby (current)",enabled=down},
        "Cancel"
    },{highlight=down and 2 or 1})
    check(ok,why or "Elevator panel unavailable")
    selector={down=down,ped=p,age=0}
    vise.log("TC Estate | Pegassi elevator menu / "..(down and "apartment" or "lobby"))
end
local function updateFloors(dt)
    local s=selector
    s.age+=dt
    local ok,x,y,z=Nav.player_coords()
    if not ok or s.age>30 or not liftContext(s.ped,saved) or not standing(s.ped) or vise.gameui.phone.is_open()
        or (s.down and not atTower(x,y,z)) or (not s.down and not lobby(x,y,z)) then
        dismissFloors()
        return
    end
    local event,row=FloorList.update()
    if event=="back" or event=="picked" or not FloorList.is_open() then
        dismissFloors()
        if event=="picked" and row==(s.down and 2 or 1) then
            check(vise.storage.get(storageKey)==saved,"Ownership changed. Reopen Properties.")
            startLift(s.down)
        end
    end
end
-- Furnishing and rest are local to an owned, streamed home. Never edit stock objects.
-- VISE model checks and measured indoor samples. Keep persisted furniture IDs stable.
local Work
local House={}
do
local decor={
 {"Armchair","0x1989c22e3874546d",0.56},
 {"Wicker chair","0x39a33d9680e1acbc",0.48},
 {"Sofa","0x92bc92d9e3970a39",1.15},
 {"Office chair","0xa1955522cd239128",0.50},
 {"Gaming chair","0x58b6e8f099bc13c8",0.52},
 {"Stool","0xcfd2538354945bc7",0.35},
 {"Lounge chair","0x0948f1bb83a6f00b",0.62},
 {"Twin bed","0xd7e65d98bd764316",1.12},
 {"Double bed","0x9b860b24a71c8c4e",1.32},
 {"Folding bed","0x0ec499c090b22065",1.08},
 {"Wardrobe","0xd2c5ea1b67598bf0",0.86},
 {"Chest of drawers","0x64d96e4fd1e2f1b5",0.74},
 {"Laundry basket","0x9e42974f5cfd7e94",0.35},
 {"Pet bed","0xdf0354eccea4ec3a",0.5},
 {"Side table","0x983f0981fdf70653",0.42},
 {"Coffee table","0x05d67f9cd923b762",0.8},
 {"Wicker table","0xfc63e377a27be4f4",0.62},
 {"Desk","0xafcab434708f45dd",0.90},
 {"Bookcase","0xdc412d3912580de9",0.72},
 {"Floor lamp","0x1a81711601ab7757",0.36},
 {"TV stand","0x5511e205a7f268ec",0.85},
}

local homeRange={[15]=72,[16]=124,[17]=112,[23]=58}
local function inside(i,x,y,z)
    local s=sites[i]
    local p=s and s.roomPoint
    if not p or math.abs(z-p[3])>15 then return false end
    -- A coarse streaming bound only. Live interior identity and floor checks
    -- still decide whether a player or furnishing belongs to this residence.
    local radius=homeRange[i] or 45
    return (x-p[1])^2+(y-p[2])^2<=radius^2
end
local function key(i) return "home_v1_"..i end
local function decodeLayout(i,raw)
    local list={}
    if raw==nil then return list end
    local rows=string.split(raw,";")
    check(rows[1]=="v1" and #rows<=13,"Layout version or size unsupported")
    for k=2,#rows do
        local a=string.split(rows[k],",")
        check(#a==5,"Incomplete layout")
        local d={num(a[1]),num(a[2]),num(a[3]),num(a[4]),num(a[5])}
        check(decor[d[1]] and inside(i,d[2],d[3],d[4]) and d[5]>=0 and d[5]<=360,"Invalid furnishing")
        table.insert(list,d)
    end
    return list
end
local function encode(list)
    local parts={"v1"}
    for _,d in ipairs(list) do
        table.insert(parts,string.format("%d,%.3f,%.3f,%.3f,%.2f",d[1],d[2],d[3],d[4],d[5]))
    end
    return table.concat(parts,";")
end
local function log(s) vise.log("TC Home | "..s) end
local room,menu,job=nil,nil,nil
local scan=0
-- Streaming can change interior handles. Compare with this lot's live
-- entrance/door samples instead of persisting a handle from another run.
local function belongs(i,id)
    -- Star Island has overlapping interiors. The ground-floor foyer has a
    -- different collision interior from both the door model and the rear room.
    if i==16 and id and id>0 and native("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",592.456,377.374,4.72)==id
        and native("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",591.844,377.035,4.72)==id then return true end
    local s=sites[i]
    local p=s and s.roomPoint
    if not p or not id or id<=0 then return false end
    return interiorAt(p[1],p[2],p[3])==id
end
local function context(i,p,x,y,z)
    if not homes[i] or not inside(i,x,y,z) or not standing(p) or native("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")~=false
        or native("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")~=false then return end
    local id=native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p)
    if id and id>0 and ((room and room.i==i and room.id==id) or belongs(i,id)) and native("INTERIOR::IS_INTERIOR_READY","i32->b",id)
        and native("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",p)==0
        and native("VISE::_IS_MISSION_ACTIVE","->b")==false then return id end
end
local function authorized(r)
    if native("MISC::_IS_SAVE_IN_PROGRESS","->b")~=false or not r or room~=r or vise.storage.get(storageKey)~=saved or vise.storage.get(key(r.i))~=r.raw then return false end
    local ok,x,y,z=Nav.player_coords()
    return ok and context(r.i,r.p,x,y,z)==r.id
end
local function store(r,list,history)
    check(authorized(r),"Home changed or unavailable")
    local raw=encode(list)
    decodeLayout(r.i,raw)
    check(vise.storage.set(key(r.i),raw)~=false and vise.storage.get(key(r.i))==raw,"Layout write failed")
    if history then r.undo=nil else r.undo=r.list end
    r.raw=raw;r.list=list;r.failed={};r.retry=nil
    log(sites[r.i][1].." saved "..#list.." pieces")
end
-- VISE queues object creation and returns a status, never an object handle.
-- Reject an existing match before enqueue. Only adopt the new mission object
-- at the requested origin, with this model, while a request is outstanding.
local function match(h,d)
    return type(h)=="string" and #h==16 and N.handle_valid(h)
        and native("ENTITY::DOES_ENTITY_EXIST","h->b",h)==true
        and native("ENTITY::IS_ENTITY_AN_OBJECT","h->b",h)==true
        and tostring(native("ENTITY::GET_ENTITY_MODEL","h->u64",h)):lower()==decor[d[1]][2]
end
local function find(d)
    for _,m in ipairs({true,false}) do
        local h=native("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE","v3,f32,u64,u64,b->h",
            d[2],d[3],d[4],0.85,decor[d[1]][2],0,m)
        if h==nil then return nil,false end
        if match(h,d) then return h,true end
    end
    return nil,true
end
local function mine(h,d,limit)
    if not match(h,d) or native("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)~=true
        or native("ENTITY::IS_ENTITY_ATTACHED","h->b",h)~=false
        or native("OBJECT::_IS_PROP_A_DOOR","h->b",h)~=false then return false end
    local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
    return finite(x) and distance(x,y,z,d)<limit
end
local function remove(h,d)
    if h and mine(h,d,0.35) then
        pcall(N.call,"OBJECT::DELETE_OBJECT","buf->",buffer.fromstring(h))
    end
end
local function dismiss()
    if menu then menu=nil end
end
local function leave()
    dismiss()
    if room then
        for d,h in pairs(room.live) do remove(h,d) end
        room=nil
    end
end
local function stopJob(reason)
    local j=job
    if not j then return end
    job=nil
    native("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",decor[j.d[1]][2])
    if reason then
        remove(j.h,j.d)
        -- A save can start between the scan, streaming and placement. Retry
        -- only automatic restores in this room. An unconfirmed queued spawn
        -- has no safe handle to retire, so never issue it a second time.
        local r=j.r
        local retryable=reason=="Location unavailable" or reason=="Placement interrupted"
            or reason=="Home unavailable" or reason=="Object queue busy"
        r.retry=r.retry or {}
        local n=r.retry[j.d] or 0
        if not j.add and room==r and retryable and (not j.sent or j.h) and n<3 then
            r.retry[j.d]=n+1
            r.failed[j.d]=nil
            log(decor[j.d[1]][1].." retry "..(n+1).." / "..reason)
            return
        end
        r.failed[j.d]=true
        log(decor[j.d[1]][1].." skipped / "..reason)
        if j.add and j.r==room then say(reason) end
    end
end
-- The two fixed beds have a headboard pivot. Sample the mattress as
-- well as the origin so it cannot extend into an existing nightstand.
local function bedSpace(r,d,omit)
    if d[1]~=8 and d[1]~=9 then return true end
    local yaw=math.rad(d[5])
    local extent=d[1]==8 and 1.14 or 1.28
    for _,scale in ipairs({.15,1,1.7}) do
        local x,y=d[2]+math.sin(yaw)*extent*scale,d[3]-math.cos(yaw)*extent*scale
        local f=exactFloor(x,y,d[4]+.9)
        if not f or math.abs(f-d[4])>.15 or not inside(r.i,x,y,f) or interiorAt(x,y,f+.7)~=r.id then return false end
        if scale>=1 and nearby({x,y,f+.57},3,.62)>0 then return false end
        for _,door in ipairs(sites[r.i].doors) do
            if distance(x,y,f+.85,door)<1.9 then return false end
        end
        for _,other in ipairs(r.list) do
            if other~=omit and distance(x,y,f,other)<.66+decor[other[1]][3] then return false end
        end
    end
    return true
end
local function fits(r,d,omit)
    if not bedSpace(r,d,omit) then return false end
    local x,y,z=d[2],d[3],d[4]
    local radius=decor[d[1]][3]
    if not inside(r.i,x,y,z) or interiorAt(x,y,z+0.7)~=r.id then return false end
    for _,door in ipairs(sites[r.i].doors) do
        if distance(x,y,z+0.85,door)<radius+1.25 then return false end
    end
    for _,other in ipairs(r.list) do
        if other~=omit and distance(x,y,z,other)<radius+decor[other[1]][3] then return false end
    end
    return true
end
local function ahead(r,k,omit)
    local radius=decor[k][3]
    local x,y,z=native("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",r.p,0,radius+0.85,0)
    local a=native("ENTITY::GET_ENTITY_HEADING","h->f32",r.p)
    check(finite(x) and finite(a),"Cannot read your position")
    local f=exactFloor(x,y,z)
    check(f and z-f>0.62 and z-f<1.24,"Face a level, clear spot")
    local d={k,x,y,f+0.012,(math.deg(a)+180)%360}
    check(fits(r,d,omit),"Leave space around doors and furniture")
    for _,o in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
        local q,w=x+o[1]*radius*0.74,y+o[2]*radius*0.74
        local ground=exactFloor(q,w,z)
        check(ground and math.abs(ground-f)<0.11 and interiorAt(q,w,z)==r.id,"Uneven or obstructed floor")
    end
    return d
end
local function clearOfPlayer(d)
    local ok,x,y,z=Nav.player_coords()
    return ok and distance(x,y,z-0.95,d)>decor[d[1]][3]+0.36
end
local function request(r,d,add,replace)
    check(not job,"Wait for the current piece")
    local hash=decor[d[1]][2]
    check(native("STREAMING::IS_MODEL_VALID","u64->b",hash)==true,"Model unavailable")
    check(pcall(N.call,"STREAMING::REQUEST_MODEL","u64->",hash),"Streaming unavailable")
    job={r=r,d=d,t=0,add=add,replace=replace}
end
local function progress(dt)
    local j=job
    local r,d=j.r,j.d
    local hash=decor[d[1]][2]
    j.t+=dt
    if j.t>9 then stopJob("Furniture timed out");return end
    if not j.sent then
        if room~=r then stopJob("Left home");return end
        if not native("STREAMING::HAS_MODEL_LOADED","u64->b",hash) then return end
        if not authorized(r) or not clearOfPlayer(d) or not fits(r,d,j.replace and r.list[j.replace] or d) then stopJob("Location unavailable");return end
        local existing,valid=find(d)
        if existing or not valid then stopJob("Matching furniture nearby");return end
        local result=native("VISE::_CREATE_OBJECT","u64,v3,b->i32",hash,d[2],d[3],d[4],false)
        if result~=1 then stopJob("Object queue busy");return end
        j.sent=true
        return
    end
    if not j.h then
        local h=find(d)
        if not h or not mine(h,d,0.12) then return end
        j.h=h
        if r~=room or not authorized(r) or not clearOfPlayer(d) then stopJob("Home unavailable");return end
        if native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",h)~=r.id then stopJob("Object outside the room");return end
        if not pcall(N.call,"ENTITY::SET_ENTITY_HEADING","h,f32->",h,math.rad(d[5])) then stopJob("Cannot turn piece");return end
        return
    end
    if not mine(j.h,d,0.2) or not authorized(r) or not clearOfPlayer(d) then stopJob("Placement interrupted");return end
    local angle=native("ENTITY::GET_ENTITY_HEADING","h->f32",j.h)
    if not finite(angle) or math.abs((math.deg(angle)-d[5]+180)%360-180)>2 then stopJob("Rotation not applied");return end
    if not pcall(N.call,"ENTITY::FREEZE_ENTITY_POSITION","h,b->",j.h,true) then stopJob("Unable to anchor");return end
    if j.add then
        local list=table.clone(r.list)
        local old=j.replace and list[j.replace]
        list[j.replace or (#list+1)]=d
        local ok,why=pcall(store,r,list)
        if not ok then stopJob(tostring(why));return end
        if old then remove(r.live[old],old);r.live[old]=nil end
        say(decor[d[1]][1].." saved")
    end
    r.live[d]=j.h;r.failed[d]=nil
    if r.retry then r.retry[d]=nil end
    log((j.add and "placed " or "restored ")..decor[d[1]][1]..string.format(" %.2f %.2f %.2f %.1f",d[2],d[3],d[4],d[5]))
    stopJob()
end
local function replaceLayout(r,list,undo)
    local before=r.list
    store(r,list,undo)
    for _,d in ipairs(before) do
        if not table.find(list,d) then remove(r.live[d],d);r.live[d]=nil end
    end
    say("Layout saved")
end
local function rest(r,hours)
    check(authorized(r) and (hours==1 or hours==4 or hours==8),"Rest unavailable")
    local before=native("CLOCK::GET_CLOCK_HOURS","->i32")
    check(type(before)=="number" and pcall(N.call,"CLOCK::ADD_TO_CLOCK_TIME","i32,i32,i32->",hours,0,0),"Clock unavailable")
    local after=native("CLOCK::GET_CLOCK_HOURS","->i32")
    log("rest "..hours.."h "..before.." -> "..tostring(after))
    say(after==(before+hours)%24 and ("Rested for "..hours..(hours==1 and " hour" or " hours")) or "Check the in-game clock")
end
local function turn(r,n,delta)
    local d=r.list[n]
    local h=r.live[d]
    check(h and mine(h,d,0.2),"Piece not loaded")
    local q=table.clone(d);q[5]=(q[5]+delta)%360
    check(bedSpace(r,q,d),"Need more space for the mattress")
    local function apply(a)
        native("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,false)
        native("ENTITY::SET_ENTITY_HEADING","h,f32->",h,math.rad(a))
        native("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,true)
    end
    apply(q[5])
    local ok,why=pcall(function()
        local a=native("ENTITY::GET_ENTITY_HEADING","h->f32",h)
        check(finite(a) and math.abs((math.deg(a)-q[5]+180)%360-180)<2,"Could not turn furniture")
        local list=table.clone(r.list);list[n]=q
        store(r,list)
    end)
    if not ok then apply(d[5]);error(why,0) end
    r.live[d]=nil;r.live[q]=h
    say("Rotation saved")
end
local function releaseOutfit(c)
 if c then native("MISC::_RELEASE_OUTFIT_COLLECTION","i32->",c) end
end
local function items(c)
 local a,seen={},{}
 for i=0,95 do
    local id=native("VISE::_GET_OUTFIT_COLLECTION_ITEM","i32,i32->u64",c,i)
    -- Only the explicit zero ID ends a collection. A failed native read
    -- must never turn a prefix into a valid wardrobe slot or shift backup.
    if id=="0x0000000000000000" then table.sort(a);return table.concat(a,",") end
    if type(id)~="string" or #id~=18 or not id:match("^0x%x+$") then return nil end
    id=string.lower(id)
    if seen[id] then return nil end
    seen[id]=true
    table.insert(a,id)
 end
 return nil
end
local function snapshot(p)
 local c=native("MISC::_REQUEST_OUTFIT_COLLECTION","->i32")
 if not c or c<0 then return end
 local copied=native("MISC::_COPY_PED_OUTFIT_TO_COLLECTION","h,i32->b",p,c)
 local s=copied and items(c)
 releaseOutfit(c)
 if s and #s>0 then return s end
end

local dressing
local function outfitKey(r,index)
 local model=native("ENTITY::GET_ENTITY_MODEL","h->u64",r.p)
 check(type(model)=="string" and #model==18 and index>=1 and index<=3,"Unknown character")
 return "look1_"..model:lower().."_"..index
end
local function remember(r,index)
 check(authorized(r) and not dressing,"Wardrobe busy")
 local raw=snapshot(r.p)
 check(raw and #raw>=18*10,"Outfit incomplete")
 local k=outfitKey(r,index)
 check(vise.storage.set(k,raw) and vise.storage.get(k)==raw,"Could not save this outfit")
 log("look saved "..index.." count="..#string.split(raw,","))
 say("Saved look "..index.." for this character")
end
local function undressJob(message)
 if not dressing then return end
 releaseOutfit(dressing.c)
 dressing=nil
 if message then say(message) end
end
local using
local function assemble(r,k,index,raw,locker)
 check(type(raw)=="string" and #raw>=180 and #raw<=1824,"Save a look first")
 local entries=string.split(raw,",")
 check(#entries>=10 and #entries<=95,"Invalid look")
 for j,id in ipairs(entries) do
    check(#id==18 and id:match("^0x%x+$") and (j==1 or entries[j-1]<id),"Invalid look")
 end
 local c=native("MISC::_REQUEST_OUTFIT_COLLECTION","->i32")
 check(c and c>=0,"No wardrobe available")
 for _,id in ipairs(entries) do
   if native("MISC::_INSERT_OUTFIT_COLLECTION_ITEM","i32,u64->b",c,id)~=true then
     releaseOutfit(c);error("Cannot assemble this outfit",0)
   end
 end
 if items(c)~=raw or native("VISE::_LOAD_OUTFIT_COLLECTION","i32->b",c)~=true then
    releaseOutfit(c);error("Clothing request declined",0)
 end
 dressing={c=c,r=r,k=k,index=index,raw=raw,t=0,locker=locker}
 log("loading look "..index)
end
local function equip(r,index)
 check(authorized(r) and not dressing,"Wardrobe busy")
 local k=outfitKey(r,index)
 local raw=vise.storage.get(k)
 assemble(r,k,index,raw,false)
end
-- Each row is a top, trousers and footwear from the two playable clothing catalogs.
-- Preserve every non-clothing item from the live collection, including body overrides.
local issued={
    dance={[2]={"48314b75","f53b2587","ba8a6a0e"}},
    garage={{"f8511dd0","5c33deb0","8cd5d915"},{"86094201","5d8591e7","d59d86ae"}},
    deli={{"a1cad9e1","c44f43f9","bf3bb660"},{"fab32f2d","f53b2587","3009898d"}},
    dock={{"1e337955","6dda00e0","7d943a92"},{"b7e3fbb9","c87c7d4c","08bbecea"}},
    survey={{"ee32f11a","436606b6","99eff349"},{"d99f400f","29f12aa7","e54125f5"}},
    bar={{"6ebec92d","4f1fd997","aa3d323f"},{"249d1f28","f53b2587","ba8a6a0e"}},
    parcel={{"f5ed0224","aeb810c7","bf3bb660"},{"d99f400f","e088ad64","3009898d"}},
    road={{"79fed639","97ef550e","231cf814"},{"324745ad","e75209b5","62f49fd3"}},
    line={{"d8f19181","31bd6365","8cd5d915"},{"fa8e0210","b32752a2","d59d86ae"}},
    ryde={{"1dedadec","4f1fd997","aa3d323f"},{"f92f9309","f53b2587","ba8a6a0e"}},
    tech={{"b3187c7c","55202a2a","8cd5d915"},{"9e7e7a99","5d8591e7","08bbecea"}},
    courier={{"124bbc01","d320d998","ed1c2082"},{"eb5f1085","7c2fe4b0","3009898d"}},
}
local clothing={}
for _,v in ipairs({0x96b79275,0xb7174333,0x3f50f104,0x34596ce1,0x1b3e549c,0x690ffee0,0x70d4be6a,0xb82d0dba,0xac641c9a,0x485ee834,0xa997270c,0x1fa32872,0xe067789f,0xac82ad6b,0x1d4c528a,0x917311a8,0x4e347dc1,0xa0e3ab7f,0x768bc00a,0xd7c6badd,0x777ec6ef}) do clothing[v]=true end
local function buildKit(p,role,before)
 local model=native("ENTITY::GET_ENTITY_MODEL","h->u64",p)
 local sex=model and ({["0xfbf1dae41545b75d"]=1,["0x6b13b6b43f959856"]=2})[model:lower()]
 if not sex or not issued[role] or not issued[role][sex] then return end
 local result={}
 for _,item in ipairs(string.split(before,",")) do
    local group=native("MISC::_GET_KIT_CATEGORY","u32->u32",tonumber(item:sub(11),16))
    if not group then return end
    if not clothing[group] then table.insert(result,item) end
 end
 for _,hash in ipairs(issued[role][sex]) do
    if not clothing[native("MISC::_GET_KIT_CATEGORY","u32->u32",tonumber(hash,16))] then return end
    table.insert(result,"0x44e21c90"..hash)
 end
 if role=="survey" or role=="road" or role=="line" or role=="dock" then
    local vest=sex==2 and "0xe4c4982d41242bbf" or role=="survey" and "0x12340f82b7c5501d" or "0xe4c4982db7c5501d"
    if native("MISC::_GET_KIT_CATEGORY","u32->u32",tonumber(vest:sub(11),16))==0xac641c9a then table.insert(result,vest) end
 end
 table.sort(result)
 return table.concat(result,",")
end
local function lockerReady(p)
 return not using and not menu and standing(p) and native("VISE::_IS_MISSION_ACTIVE","->b")==false
    and native("MISC::_IS_SAVE_IN_PROGRESS","->b")==false and native("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")==false
    and native("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")==false
end
function House.locker(page,person,role)
 local p=Helpers.player_ped()
 check(p and Bank.account==person and Bank.owner()==person,"Reopen Work")
 local root="crew1_"..person.."_"..outfitKey({p=p},1)
 local roles={{"deli","Food service"},{"dock","Warehouse"},{"survey","Construction"},{"bar","Bartender"},{"garage","Mechanic"},{"parcel","Parcel run"},{"road","Road survey"},{"line","Utility crew"},{"ryde","RydeMe"},{"courier","Courier"},{"tech","Field technician"}}
 if tostring(native("ENTITY::GET_ENTITY_MODEL","h->u64",p)):lower()=="0x6b13b6b43f959856" then table.insert(roles,{"dance","Club dancer"}) end
 local label="Work locker"
 if role then
    for _,v in ipairs(roles) do if v[1]==role then label=v[2];break end end
    check(label~="Work locker","Unknown job")
 end
 local kit=root..(role and "_job_"..role or "_kit")
 local old,wear=root.."_old",root.."_worn"
 local function ready()
    check(not dressing and lockerReady(p) and Bank.owner()==person and root=="crew1_"..person.."_"..outfitKey({p=p},1),"Stand on foot with the same character")
    local raw=snapshot(p)
    check(raw and #raw>=180 and #raw<=1824,"Incomplete outfit")
    return raw
 end
 local function write(k,s)
    check(vise.storage.set(k,s) and vise.storage.get(k)==s,"Could not save outfit")
 end
 local function apply(k)
    local before=ready()
    local raw=vise.storage.get(k)
    check(before~=raw,"Already wearing this outfit")
    if k==kit and (vise.storage.get(wear)~=before or not vise.storage.get(old)) then write(old,before) end
    assemble({p=p,id=person},k,k==kit and "uniform" or "off duty",raw,true)
    dressing.wear=wear;dressing.restore=k==old
    say("Changing clothes. Stay on foot.")
 end
 local options={
    {"Save current uniform",function()
        page({{"Cancel",function() end},{"Save this outfit",function()
            local before=ready()
            write(kit,before)
            say(label.." / Uniform saved")
        end,"Replaces your work uniform only"}},"Save uniform?")
    end,"Dress first, then save this look"},
    {"Wear uniform",vise.storage.get(kit) and function() apply(kit) end or nil,"Stores your current look first"},
    {"Change back",vise.storage.get(old) and function() apply(old) end or nil,"Restore your pre-shift look"},
 }
 if not role then
    local function directory(from)
        local list={}
        for i=from,math.min(from+5,#roles) do
            local key,title=unpack(roles[i])
            table.insert(list,{title,function() House.locker(page,person,key) end,
                vise.storage.get(root.."_job_"..key) and "Uniform saved" or "Set up uniform"})
        end
        if from+6<=#roles then table.insert(list,{"More jobs",function() directory(from+6) end}) end
        table.insert(list,{"Back",function() end})
        page(list,"Job uniforms")
    end
    table.insert(options,{"Job uniforms",function() directory(1) end,"Separate look for each job"})
 else
    local policy=vise.storage.get(kit.."_mode") or "default"
    table.insert(options,{"Clock-in uniform",function()
        local function set(mode)
            return function() write(kit.."_mode",mode);say("Updated for your next shift") end
        end
        page({{"Saved or issued",set("default"),"Use saved look first, otherwise workwear"},
            {"Issued workwear",set("issued"),"Use the employer outfit"},
            {"Off",set("off"),"Keep your own clothes"},
            {"Back",function() end}},label)
    end,policy=="off" and "Off" or policy=="issued" and "Issued workwear" or "Saved or issued"})
    table.insert(options,{"Use wardrobe look",function()
        ready()
        local list={}
        for i=1,3 do
            local source=outfitKey({p=p},i)
            local raw=vise.storage.get(source)
            table.insert(list,{"Look "..i,raw and function()
                page({{"Cancel",function() end},{"Assign look",function()
                    ready()
                    check(vise.storage.get(source)==raw and #raw>=180 and #raw<=1824,"Look changed")
                    write(kit,raw)
                    say(label.." / Look "..i.." assigned")
                end,"Copies this look into the job slot"}},label)
            end or nil,raw and "Copy from your home wardrobe" or "Empty"})
        end
        table.insert(list,{"Back",function() end})
        page(list,"Wardrobe")
    end,"Assign one of your three saved looks"})
 end
 table.insert(options,{"Back",function() end})
 page(options,label)
end
local function dressTick(dt)
 local j=dressing
 if not j then return end
 j.t+=dt
 if j.t>10 then undressJob("Wardrobe interrupted");return end
 if j.locker then
    if not lockerReady(j.r.p) or Bank.owner()~=j.r.id or vise.storage.get(j.k)~=j.raw
        or not j.k:find(outfitKey(j.r,1),1,true) then undressJob("Uniform change interrupted");return end
 elseif room~=j.r or not authorized(j.r) or native("ENTITY::GET_ENTITY_MODEL","h->u64",j.r.p)==nil
    or outfitKey(j.r,j.index)~=j.k then undressJob("Wardrobe interrupted");return end
 if j.applied then
    if j.t<0.8 then return end
    local same=snapshot(j.r.p)==j.raw
    if same and j.wear then
        local tag=j.restore and "off" or j.raw
        if not vise.storage.set(j.wear,tag) or vise.storage.get(j.wear)~=tag then
            undressJob("Restore your off-duty look before switching again");return
        end
    end
    if same and j.clear and vise.storage.get(j.clear)==j.expected then
        if not vise.storage.set(j.clear,"off") or vise.storage.get(j.clear)~="off" then
            undressJob("Off-duty recovery will retry");return
        end
    end
    log("look "..j.index.." verified="..tostring(same))
    undressJob(same and ("Wearing look "..j.index) or "Could not verify outfit")
    return
 end
 local req=native("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION","i32->h",j.c)
 if not req or native("MISC::_HAS_OUTFIT_REQUEST_LOADED","h->b",req)~=true then return end
 local res=native("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED","h,h,b->b",j.r.p,req,false)
 log("outfit apply="..tostring(res))
 if not res then undressJob("Outfit unavailable");return end
 j.applied=true;j.t=0
end

-- The job token lasts through all three tickets. Save an exact recovery pair
-- before a change, and leave subsequent outfit edits by the player alone.
do
local token,worn,checkedRoot
local recovering={}
local timer=0
local function save(k,value)
 return vise.storage.set(k,value) and vise.storage.get(k)==value
end
local function apply(p,id,k,label,raw,tag,restore)
 assemble({p=p,id=id},k,label,raw,true)
 dressing.wear=tag;dressing.restore=restore;dressing.automatic=true
end
local function auto(dt)
 local role,id,session=Work.uniformRole()
 if dressing then
    if dressing.automatic then
        local j=dressing
        if not j.restore and not j.applied and session~=token then undressJob()
        elseif not lockerReady(j.r.p) then
            j.wait=(j.wait or 0)+dt
            if j.wait>12 or j.r.p~=Helpers.player_ped() then
                log("deferred uniform "..j.index)
                undressJob();token=nil;checkedRoot=nil
            end
        else dressTick(dt) end
    end
    return
 end
 timer-=dt
 if timer>0 then return end
 timer=.35
 local p=Helpers.player_ped()
 if not p then return end
 local owner=Bank.owner()
 if not owner then return end
 local root="crew1_"..owner.."_"..outfitKey({p=p},1)
 -- Scope the fast path to the current owner and ped model. A switch must
 -- revisit the other character's pending record even when both are off duty.
 if root==checkedRoot and session==token and (session or not worn) then return end
 if not lockerReady(p) then return end
 if root~=checkedRoot then worn=nil;token=nil;checkedRoot=nil end
 local old,tag,pending=root.."_old",root.."_worn",root.."_auto"
 if not checkedRoot or worn then
    local previous=vise.storage.get(old)
    local expected=vise.storage.get(pending)
    if expected and #expected>=180 and previous then
        local now=snapshot(p)
        if not now or #now<180 then return end
        if recovering[root]==expected and now~=previous and now~=expected then
            -- The host applied a different outfit while restoring. Leave the
            -- backup alone until the player chooses Change back in Work.
            timer=3;return
        end
        if now==expected and previous~=now then
            -- Keep the pair intact until dressTick verifies the exact look.
            -- An interrupted request returns here before another shift can start.
            checkedRoot=nil;token=nil;worn=nil
            apply(p,owner,old,"off duty",previous,tag,true)
            recovering[root]=expected
            dressing.clear=pending;dressing.expected=expected
            log("restoring duty outfit")
            return
        end
        -- Already restored, or the player deliberately changed clothes.
        check(save(pending,"off"),"Off-duty recovery pending")
    end
    recovering[root]=nil;worn=nil;token=nil;checkedRoot=root
 end
 if not role or not session or owner~=id then return end
 local kit=root.."_job_"..role
 local mode=vise.storage.get(kit.."_mode")
 if mode=="off" then token=session;return end
 local before=snapshot(p)
 check(before and #before>=180 and #before<=1824,"Incomplete outfit")
 local personal=mode~="issued" and vise.storage.get(kit)
 local raw=personal or buildKit(p,role,before)
 if not raw or raw==before then token=session;return end
 -- Stage and read back the collection before replacing either record.
 -- dressTick applies it on a later tick, after both writes are verified.
 apply(p,id,pending,role,raw,tag,false)
 check(save(old,before) and save(pending,raw),"Uniform backup unavailable")
 token=session;worn=root
 log("auto uniform "..role..(personal and " saved" or " issued"))
end
function House.uniformTick(dt)
 local ok,msg=pcall(auto,dt)
 if not ok then
    if dressing and dressing.automatic then undressJob() end
    log("uniform skipped "..tostring(msg))
    timer=3
 end
end
end
local function inScenario(p)
    return native("TASK::PED_HAS_USE_SCENARIO_TASK","h->b",p)
end
local function reachable(r,d)
    if not d or not mine(r.live[d],d,0.35) then return false end
    local x,y,z=location()
    return distance(x,y,z-0.9,d)<=2.85 and math.abs(z-0.9-d[4])<0.8
end
local function beginUse(r,d,hours)
    check(not using and not dressing and authorized(r) and reachable(r,d),"Move closer to the furniture")
    local k=d[1]
    check(k<=10 and (k<=7 and not hours or k>=8 and (hours==1 or hours==4 or hours==8)),"Invalid activity")
    check(inScenario(r.p)==false,"Finish the current action first")
    local offset=if k==8 then 1.14 elseif k==9 then 1.28 else 0
    local yaw=math.rad(d[5])
    local x,y=d[2]+math.sin(yaw)*offset,d[3]-math.cos(yaw)*offset
    local z=d[4]+(k==9 and .70 or hours and 0.58 or k==6 and 0.41 or 0.46)
    check(inside(r.i,x,y,z) and interiorAt(x,y,z)==r.id,"Turn the furniture away from the wall")
    local code=hours and 0x382DEFF5 or k==3 and 0xDCB81ADD or 0xCE2530B4
    local h=r.live[d]
    local a,b,c=location()
    vise.events.emit("trashcat:using_furniture",true)
    native("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY","h,h,b->",r.p,h,true)
    check(pcall(N.call,"TASK::TASK_START_SCENARIO_AT_POSITION","h,u32,v3,f32,i32,b,b,u32,f32,b->",
        r.p,code,x,y,z,math.rad((d[5]+180)%360),hours and 6500 or 60000,false,true,0,0,false),"Animation unavailable")
    using={r=r,h=h,d=d,x=a,y=b,z=c,hours=hours,t=0,next=0,anchor={k,x,y,z}}
    log("using "..decor[k][1])
end
local function finishUse(cancel)
    local u=using
    if not u then return end
    using=nil
    local p=u.r.p
    if cancel and u.started and room==u.r and standing(p) and context(u.r.i,p,location())==u.r.id and inScenario(p) and mine(u.h,u.d,.35) then
        local x,y,z=location()
        if distance(x,y,z,u.anchor)<1 then
            native("TASK::CLEAR_PED_TASKS_IMMEDIATELY","h,b,b->",p,false,false)
            Helpers.teleport_entity(p,u.x,u.y,u.z)
        end
    end
    quiet=.6
    log("finished "..decor[u.d[1]][1].." "..string.format("%.1fs",u.t))
end
local function useTick(dt,paused)
    local u=using
    local r=u.r
    u.t+=dt
    if room~=r or r.p~=Helpers.player_ped() or r.live[u.d]~=u.h then finishUse(false);return end
    local activeTask=inScenario(r.p)
    if not activeTask then
        u.missing=(u.missing or 0)+dt
        if u.missing>(u.started and .22 or 2) then finishUse(false);return end
    else u.missing=0 end
    native("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY","h,h,b->",r.p,u.h,true)
    if u.t>=u.next then
        u.next=u.t+.25
        vise.events.emit("trashcat:using_furniture",true)
        if not mine(u.h,u.d,.35) or vise.storage.get(storageKey)~=saved then finishUse(false);return end
        if activeTask and not u.started then
            u.started=true
            log("scenario started "..u.d[1])
        end
    end
    if House.input()==1 then u.cancel=true end
    if paused or (u.cancel and u.started) or u.t>(u.hours and 5.5 or 55) then finishUse(true);return end
    if u.hours and not u.cancel and u.started and activeTask and u.t>=3 and not u.applied then
        local x,y,z=location()
        if distance(x,y,z,u.anchor)>0.85 then finishUse(true);return end
        if not authorized(r) then return end
        u.applied=true
        rest(r,u.hours)
    end
end

local function setting(r,field,value)
    local k=field.."1_"..r.i
    check(authorized(r) and vise.storage.set(k,value) and vise.storage.get(k)==value,"Could not save home settings")
end
local lights={{"Off"},{"Evening",255,155,82,4,38},{"Warm",255,185,118,5,90},{"Daylight",231,241,255,6,115}}
local function lightTick(r)
    r.light=r.light or tonumber(vise.storage.get("light1_"..r.i)) or 1
    local l=lights[r.light]
    if not l or not l[2] then return end
    local n=0
    for _,d in ipairs(r.list) do
        if d[1]==20 and r.live[d] then
            native("GRAPHICS::DRAW_LIGHT_WITH_RANGE","v3,i32,i32,i32,f32,f32->",d[2],d[3],d[4]+1.45,l[2],l[3],l[4],l[5],l[6])
            n+=1
            if n==3 then break end
        end
    end
end

local animals={{"House cat","0xe69175f200b551c1"},{"Labrador","0x90672f82474e460f"},{"German shepherd","0x1cfe14f55d98ce23"},{"Chihuahua","0x4cef56f74a60d46a"}}
local pet,arrival
local function scanPed(a,rad)
    local s=native("ITEMSETS::CREATE_ITEMSET","b->i32",true)
    if not s or s<0 then return nil,false end
    local ok,h=pcall(function()
        check(native("ITEMSETS::IS_ITEMSET_VALID","i32->b",s),"No set")
        local count=native("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",a.x,a.y,a.z,rad,s,1)
        check(count and count>=0 and count<32,"No safe ped query")
        for j=0,count-1 do
            local k=itemIndex(s,j)
            local other=k and native("MISC::_GET_PED_FROM_INDEXED_ITEM","i32->h",k)
            if other and exists(other,a.hash) then return other end
        end
    end)
    native("ITEMSETS::DESTROY_ITEMSET","i32->",s)
    return ok and h or nil,ok
end
House.findPed=scanPed
local function ourPet(a)
    return a and a.h and exists(a.h,a.hash) and a.h~=Helpers.player_ped()
        and native("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",a.h)==true
end
local function retire(a)
    if ourPet(a) then
        pcall(N.call,"PED::DELETE_PED","buf->",buffer.fromstring(a.h))
        log("pet dismissed "..a.k)
    end
    if a==pet then pet=nil end
end
local function placePet(r,k,x,y,z)
    check(authorized(r) and animals[k] and not arrival and not pet,"Pet busy")
    check(not r.petUnconfirmed,"Leave and return before trying another pet")
    local hash=animals[k][2]
    check(native("STREAMING::IS_MODEL_VALID","u64->b",hash)==true,"Pet unavailable")
    check(pcall(N.call,"STREAMING::REQUEST_MODEL","u64->",hash),"Cannot load pet")
    arrival={r=r,k=k,x=x,y=y,z=z,hash=hash,t=0}
end
local function endArrival(why)
    if not arrival then return end
    native("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",arrival.hash)
    if why then log("pet "..why);if arrival.adopt then say("Pet unavailable. Try a clear spot.") end end
    arrival=nil
end
local function retryPet(a)
    if a.adopt or room~=a.r then return end
    local r=a.r
    r.petRetries=(r.petRetries or 0)+1
    if r.petRetries<=3 then
        r.checkedPet=false
        r.petRetryWait=.5*r.petRetries
        log("retry saved pet "..r.petRetries)
    end
end
local function petTick(dt)
    if pet and (pet.r~=room or not ourPet(pet)) then retire(pet) end
    local a=arrival
    if not a then return end
    a.t+=dt
    if a.t>9 then
        if not a.sent then retryPet(a) else a.r.petUnconfirmed=true end
        endArrival("timeout");return
    end
    if not a.sent then
        if not authorized(a.r) then retryPet(a);endArrival("cancelled");return end
        if not native("STREAMING::HAS_MODEL_LOADED","u64->b",a.hash) then return end
        local h,ok=scanPed(a,6)
        if h or not ok then retryPet(a);endArrival("area busy");return end
        local code=native("VISE::_CREATE_PED","u64,v3,f32->i32",a.hash,a.x,a.y,a.z,0)
        log("pet queued "..a.k.." result="..tostring(code))
        if code==nil then a.r.petUnconfirmed=true end
        if code~=1 then endArrival("refused");return end
        a.sent=true;return
    end
    local h=scanPed(a,1.45)
    if h then
        a.h=h
        if not ourPet(a) then
            if not a.report then a.report=true;log("pet handle mission="..tostring(native("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h))) end
            return
        end
        endArrival()
        if room~=a.r or not authorized(a.r) then retire(a);retryPet(a);return end
        if a.adopt then
            local raw=string.format("%d,%.3f,%.3f,%.3f",a.k,a.x,a.y,a.z)
            local ok=pcall(setting,a.r,"pet",raw)
            if not ok then retire(a);say("Pet could not be saved");return end
            say(animals[a.k][1].." lives here now")
        end
        pet=a
        native("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,true)
        native("ENTITY::SET_ENTITY_ALPHA","h,i32,b->",h,255,false)
        native("TASK::TASK_WANDER_IN_AREA","h,v3,f32,f32,f32,b->",h,a.x,a.y,a.z,2.4,0.6,3.0,false)
        log("pet present "..a.k)
    end
end

local function adopt(r,k)
    check(not animals[tonumber((vise.storage.get("pet1_"..r.i) or ""):match("^(%d+),"))],"Rehome your pet first")
    local d=ahead(r,13)
    placePet(r,k,d[2],d[3],d[4]+.35)
    arrival.adopt=true
    r.checkedPet=true
end
local function welcome(r)
    if r.checkedPet or arrival or pet or r.petUnconfirmed or (r.petRetryWait or 0)>0 then return end
    r.checkedPet=true
    local raw=vise.storage.get("pet1_"..r.i)
    if not raw or raw=="" then return end
    local a=string.split(raw,",")
    local k,x,y,z=tonumber(a[1]),tonumber(a[2]),tonumber(a[3]),tonumber(a[4])
    if not animals[k] or not finite(x) or not finite(y) or not finite(z) then return end
    if not fits(r,{13,x,y,z}) then retryPet({r=r});return end
    local f=exactFloor(x,y,z)
    if not f or math.abs(f+.36-z)>=.25 then retryPet({r=r});return end
    placePet(r,k,x,y,z)
end

-- Optional driveway model restoration. A manual bay always takes priority.
-- Persistent parking shares the player's validated Motors delivery marker.
local function bay(i)
    if homes[i] and homes[i][1] then return homes[i] end
end
local function reserve(r,model)
    check(not delivery and (model=="" or (garage[model]==r.i and bay(r.i))),"Assign a Motors car and bay first")
    setting(r,"park",model)
    say(model=="" and "Auto parking off" or "Reserved for "..byName[model][2])
end
local parkIn=0
local function parkTick(dt)
    parkIn-=dt
    if parkIn>0 or not homes or delivery then return end
    parkIn=3
    local ok,x,y,z=Nav.player_coords()
    if not ok then return end
    for i in pairs(homes) do
        local b=sites[i].roomPoint and bay(i)
        if not b then continue end
        local dist=(x-b[1])^2+(y-b[2])^2
        if dist<36 or dist>1600 or math.abs(z-b[3])>=5 then continue end
        local model=vise.storage.get("park1_"..i)
        if not model or garage[model]~=i or not byName[model] or hold[model] then continue end
        local hash=vehicleHash(model)
        if exists(live[model],hash) or not safeParking(i,model,true) then continue end
        local floor=exactFloor(b[1],b[2],b[3])
        if not floor or native("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",b[1],b[2],floor+.8)~=0 then continue end
        local dest={b[1],b[2],floor,b[4]}
        local ok=pcall(dispatch,model,dest,i)
        if ok then log("parking requested "..model);parkIn=30;return end
    end
end

local groups={"Seating","Bedroom","Tables and decor"}
local function options(r,page,n)
    local rows,actions={},{}
    local function add(text,fn,enabled)
        table.insert(rows,{text=text,enabled=enabled~=false})
        table.insert(actions,fn)
    end
    local function gotoPage(p,j) return function() House.open(p,j) end end
    local function done() end
    if page=="root" then
        add("Rest at home",gotoPage("rest"))
        add("Add furniture",gotoPage("catalog"),#r.list<12)
        add("My furniture",gotoPage("pieces"),#r.list>0)
        local nearUse,best
        for i,d in ipairs(r.list) do
            if d[1]<=12 and reachable(r,d) then
                local x,y,z=location()
                local dist=distance(x,y,z-.9,d)
                if not best or dist<best then nearUse,best=i,dist end
            end
        end
        if nearUse then
            add("Use "..decor[r.list[nearUse][1]][1],gotoPage("use",nearUse))
        end
        add("Lighting",gotoPage("light"))
        add("Pets",gotoPage("pets"),not arrival)
        add("Persistent parking",gotoPage("park"),sites[r.i][6]>0)
        add("Undo last change",function() replaceLayout(r,r.undo,true) end,r.undo~=nil)
        add("Restore original layout",gotoPage("clear"),#r.list>0)
        add("Done",done)
    elseif page=="light" then
        for k,l in ipairs(lights) do
            add(l[1]..(k==r.light and "   /   current" or ""),function()
                setting(r,"light",tostring(k));r.light=k;say("Floor lamps / "..l[1])
            end)
        end
        add("Back",gotoPage("root"))
    elseif page=="pets" then
        local k=tonumber((vise.storage.get("pet1_"..r.i) or ""):match("^(%d+),"))
        if animals[k] then
            add(animals[k][1]..(pet and "   /   at home" or "   /   away"),done,false)
            if not pet and not r.petUnconfirmed then
                add("Try bringing pet home",function()
                    r.petRetries=nil;r.petRetryWait=nil;r.checkedPet=nil;welcome(r)
                end)
            end
            add("Rehome pet",gotoPage("rehome"))
        else
            for id,v in ipairs(animals) do add("Adopt "..v[1],function() adopt(r,id) end) end
        end
        add("Back",gotoPage("root"))
    elseif page=="rehome" then
        add("Keep pet",done)
        add("Confirm rehoming",function()
            check(not arrival,"Wait for your pet")
            setting(r,"pet","");retire(pet);say("Pet rehomed")
        end)
    elseif page=="park" then
        local current=vise.storage.get("park1_"..r.i)
        add("Back",gotoPage("root"))
        for _,c in ipairs(cars) do
            if garage[c[1]]==r.i then
                add(c[2]..(current==c[1] and "   /   reserved" or ""),function() reserve(r,c[1]) end,bay(r.i)~=nil)
            end
        end
        if #rows==1 then add("Assign a car with Motors first",done,false) end
        add("Turn off auto parking",function() reserve(r,"") end,current~=nil and current~="")
    elseif page=="use" then
        local d=r.list[n]
        check(reachable(r,d),"Move closer to the furniture")
        if d[1]<=7 then
            add("Sit down",function() beginUse(r,d) end)
        elseif d[1]<=10 then
            for _,h in ipairs({1,4,8}) do
                add("Sleep "..h..(h==1 and " hour" or " hours"),function() beginUse(r,d,h) end)
            end
        else
            for j=1,3 do
                local key=outfitKey(r,j)
                local taken=vise.storage.get(key)~=nil
                add("Wear look "..j,function()
                    check(reachable(r,d),"Return to your wardrobe");equip(r,j)
                end,taken)
                add((taken and "Replace look " or "Save as look ")..j,function()
                    check(reachable(r,d),"Return to your wardrobe")
                    if taken then House.open("replace",n*10+j) else remember(r,j) end
                end)
            end
        end
        add("Back",gotoPage("root"))
    elseif page=="replace" then
        add("Cancel",done)
        add("Overwrite look "..n%10,function()
            check(reachable(r,r.list[math.floor(n/10)]),"Return to your wardrobe");remember(r,n%10)
        end)
    elseif page=="rest" then
        add("Cancel",done)
        for _,h in ipairs({1,4,8}) do add("Rest "..h..(h==1 and " hour" or " hours"),function() rest(r,h) end) end
    elseif page=="catalog" then
        for k,name in ipairs(groups) do add(name,gotoPage("group",k)) end
        add("Back",gotoPage("root"))
    elseif page=="group" then
        for k=(n-1)*7+1,n*7 do
            add(decor[k][1],function()
                check(#r.list<12,"Home is full")
                request(r,ahead(r,k),true)
            end)
        end
        add("Back",gotoPage("catalog"))
    elseif page=="pieces" then
        for k,d in ipairs(r.list) do add(k.."  "..decor[d[1]][1],gotoPage("piece",k)) end
    elseif page=="piece" then
        local d=r.list[n]
        if d[1]<=12 then add("Use "..decor[d[1]][1],gotoPage("use",n),reachable(r,d)) end
        add("Move in front of me",function() request(r,ahead(r,d[1],d),true,n) end)
        add("Turn left 15 degrees",function() turn(r,n,15) end)
        add("Turn right 15 degrees",function() turn(r,n,-15) end)
        add("Turn around",function() turn(r,n,180) end)
        add("Remove "..decor[d[1]][1],gotoPage("remove",n))
        add("Back",gotoPage("pieces"))
    elseif page=="remove" then
        add("Cancel",done)
        add("Confirm removal",function()
            local list=table.clone(r.list);table.remove(list,n);replaceLayout(r,list)
        end)
    elseif page=="clear" then
        add("Cancel",done)
        add("Remove all my additions",function() replaceLayout(r,{}) end)
    end
    return rows,actions
end
function House.draw()
    if using then
        local ui=vise.ui
        local x=math.floor(ui.viewport_size()*.5)-127
        ui.draw_rect(x,76,254,34,.045,.078,.090,.94,8)
        ui.draw_text(x+16,85,using.hours and "Sleeping   /   B or Backspace to rise" or "Seated   /   B or Backspace to stand",1,.93,.8,1)
        return
    end
    local task=Work and Work.panel()
    if task and task.onCall then return end
    if task and task.game then Work.drawShift(vise.ui,task);return end
    if not task and (not menu or not room) then return end
    local view=task or menu
    local ui=vise.ui
    local sw,sh=ui.viewport_size()
    local rows=view.rows
    local w,h=task and 390 or 338,118+32*#rows
    local x,y=math.floor(sw*0.05),math.max(12,math.min(math.floor(sh*0.22),sh-h-12))
    local function box(a,b,c,d,r,g,blue,alpha,rad) ui.draw_rect(x+a,y+b,c,d,r,g,blue,alpha,rad or 0) end
    local function text(a,b,s,r,g,blue) ui.draw_text(x+a,y+b,s,r,g,blue,1) end
    box(0,0,w,h,.045,.078,.090,.97,10)
    box(14,15,4,32,.98,.69,.37,1,2)
    text(28,12,task and "DAYBOOK" or string.upper(sites[room.i][1]),1,.91,.77)
    text(28,33,view.title,.73,.82,.82)
    text(271,12,task and "LEONIDA" or tostring(#room.list).." / 12",.73,.82,.82)
    for i,row in ipairs(rows) do
        local top=58+32*(i-1)
        if view.at==i then
            box(10,top,w-20,30,.61,.89,.81,1,5)
            text(23,top+7,row.text,.035,.115,.112)
        elseif row.enabled then text(23,top+7,row.text,.94,.96,.97)
        elseif task then text(23,top+7,row.text,.74,.83,.9)
        else text(23,top+7,row.text,.46,.55,.55) end
    end
    text(18,h-49,view.tip,.99,.79,.55)
    text(18,h-26,"D-pad   Move       A   Select       B   Back",.74,.83,.83)
end
local captions={light="Lighting",pets="Pets",park="Persistent parking",rehome="Rehome pet",replace="Save current outfit",root="At home",rest="Rest",catalog="Add furniture",pieces="My furniture",
    clear="Restore layout",remove="Remove a piece"}
local function parent(m)
    if m.page=="root" then return end
    if m.page=="rehome" then House.open("pets")
    elseif m.page=="replace" then House.open("use",math.floor(m.n/10))
    elseif m.page=="group" then House.open("catalog")
    elseif m.page=="piece" then House.open("pieces")
    elseif m.page=="remove" then House.open("piece",m.n)
    else House.open("root") end
end
function House.open(page,n)
    check(not job and not FloorList.is_open() and authorized(room),"Home busy")
    local rows,actions=options(room,page,n)
    local title=captions[page] or (page=="group" and groups[n] or decor[room.list[n][1]][1])
    local tip="Changes save automatically"
    if page=="pets" then tip="Face a clear spot to adopt"
    elseif page=="park" then tip=bay(room.i) and "One reserved car per home" or "Mark a bay outside in Properties"
    elseif page=="light" then tip="Applies to the first 3 floor lamps"
    elseif page=="use" then tip=room.list[n][1]<=10 and "B to get up early" or "Looks are saved by character"
    elseif page=="group" or page=="piece" then tip="Face a clear spot before placing"
    elseif page=="rest" then tip="Advances the in-game clock"
    elseif page=="clear" then tip="Original furnishings stay in place" end
    local initial=1
    while initial<#rows and not rows[initial].enabled do initial+=1 end
    menu={rows=rows,actions=actions,age=0,at=initial,page=page,n=n,title=title,tip=tip,held=true}
    log(sites[room.i][1].." / "..page)
end
function House.target(x,y,z)
    if room and not job and inside(room.i,x,y,z) then
        return "home",room.i,sites[room.i],"HOME / "..sites[room.i][1]
    end
end
-- Only automatic restores wait. Door keys, lighting for live pieces and
-- user-initiated actions keep their existing input and validation paths.
local function readyForRestore(r)
    if native("STREAMING::IS_LOAD_SCENE_ACTIVE","->b")~=false
        or native("ENTITY::HAS_COLLISION_LOADED_AROUND_ENTITY","h->b",r.p)~=true
        or native("ENTITY::IS_ENTITY_WAITING_FOR_WORLD_COLLISION","h->b",r.p)~=false then
        r.settled=false;r.age=0
        return false
    end
    if r.settled then return true end
    if r.age<2.25 then return false end
    r.settled=true
    return true
end
function House.tick(dt,paused)
    if room and not room.settled then room.age+=dt end
    if room and room.petRetryWait then
        room.petRetryWait-=dt
        if room.petRetryWait<=0 then room.petRetryWait=nil end
    end
    if job then progress(dt) end
    scan-=dt
    if scan<=0 then
        scan=room and 0.35 or 0.6
        local found,id,p
        if homes then
            local ok,x,y,z=Nav.player_coords()
            for i in pairs(homes) do
                if sites[i].roomPoint and ok then
                    if inside(i,x,y,z) then
                        p=Helpers.player_ped()
                        id=context(i,p,x,y,z)
                        if id then found=i;break end
                    end
                end
            end
        end
        if room and (found~=room.i or p~=room.p or id~=room.id or vise.storage.get(storageKey)~=saved
            or vise.storage.get(key(room.i))~=room.raw) then leave() end
        if found and not room and vise.storage.get(storageKey)==saved then
            local raw=vise.storage.get(key(found))
            local ok,list=pcall(decodeLayout,found,raw)
            if ok then
                room={i=found,p=p,id=id,raw=raw,list=list,live={},failed={},age=0}
                log("entered "..sites[found][1].." / "..id.." / "..#list.." pieces")
            else log(tostring(list));scan=8 end
        end
        if room and not job and not paused and not menu and authorized(room) and readyForRestore(room) then
            welcome(room)
            for _,d in ipairs(room.list) do
                if room.live[d] and not match(room.live[d],d) then room.live[d]=nil end
                if not room.live[d] and not room.failed[d] and clearOfPlayer(d) and fits(room,d,d) then
                    room.failed[d]=true
                    request(room,d,false)
                    break
                end
            end
        end
    end
    petTick(dt)
    if room then lightTick(room) end
    if using then useTick(dt,paused);return true end
    if dressing then if not dressing.automatic then dressTick(dt) end;return true end
    if not paused and not menu and not job and not arrival then parkTick(dt) end
    if not menu then return false end
    menu.age+=dt
    if paused or menu.age>60 or not room then dismiss();return true end
    local pressed=House.input()
    for _,action in ipairs({0x911CB09E,0x4403F97F,0xAD7FCC5B,0x65F9EC5B,0x43DBF61F,0x308588E6,
        0x6319DB71,0x05CA7C52,0xA65EBAB4,0xDEB34313,0xC7B5340A,0x156F7119}) do
        native("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,action,false)
    end
    local m=menu
    local action=not m.held and pressed or 0
    m.held=pressed~=0
    if action~=0 then m.age=0 end
    if action==2 or action==3 then
        repeat m.at=(m.at-1+(action==2 and -1 or 1))%#m.rows+1 until m.rows[m.at].enabled
    elseif action==1 or action==4 then
        dismiss()
        check(authorized(room),"Return inside the home")
        if action==1 then parent(m) elseif m.rows[m.at].enabled then m.actions[m.at]() end
        quiet=0.5
    end
    return true
end
function House.shutdown()
    finishUse(true);undressJob();retire(pet);endArrival()
    stopJob("Cancelled");leave()
end
House.matches=belongs
House.dismiss=dismiss
-- Ownership supplies the only assisted exit at some addresses. Check the
-- player's current position again when confirming, even if the menu is old.
function Bank.requireExit(i)
    if i==6 then
        check(not atTower(location()),"Return to lobby first")
    elseif sites[i].roomPoint and inside(i,location()) then
        local p=Helpers.player_ped()
        check(p and native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p)==0,
            "Step outside before releasing this property")
    end
end
-- Test seam
end
local Threshold={}
local function target(x,y,z)
    if homes[6] then
        if lobby(x,y,z) and distance(x,y,z,foyer)<=16 then return "up",6,foyer,"PEGASSI - ELEVATOR" end
        if atTower(x,y,z) and vise.storage.get("pegassi_lobby") then
            return "down",6,tower,"PEGASSI - ELEVATOR"
        end
    end
    for i=13,#sites do
        local s=sites[i]
        if not homes[i] and distance(x,y,z,s.sign)<=3.5 then
            if review==i then return "confirm",i,s.sign,"CONFIRM "..s[1].." / "..cash(s[5]) end
            return "review",i,s.sign,"FOR SALE / "..s[1].." / "..cash(s[5])
        elseif homes[i] and distance(x,y,z,s)<85 then
            if distance(x,y,z,s)<14 then Threshold.prime(i) end
            local closest,limit=nil,2.3
            for _,d in ipairs(s.doors) do
                local r=distance(x,y,z,d)
                if r<limit then closest,limit=d,r end
            end
            if closest then return "door",i,closest end
        end
    end
    return House.target(x,y,z)
end
-- Resolve the living object first. Never treat a listing key as a runtime handle.
-- Temporary owner requests. Only measured front panels qualify for more than a lock request.
local keys={}
local lastDoor,retryDoor=nil,0
local function releaseKey(id)
    local d=keys[id]
    if not d then return end
    if d.mask~=0 then
        if not pcall(N.call,"OBJECT::_REQUEST_SET_DOOR_FLAGS","u64,b,i32,i32,i32->",id,true,0,0,d.mask) then
            if not d.warned then vise.log("TC Key | release pending "..id);d.warned=true end
            return
        end
        vise.log("TC Key | released "..id.." locked="..tostring(native("OBJECT::_IS_LOCKED_DOOR","u64->b",id)))
    end
    keys[id]=nil
end
-- Reapplying a stuck state to an open leaf can pin it open. Restore the
-- original lock first and let game physics pull the leaf closed. Never
-- defer the lock, force a panel transform or hold a request indefinitely.
function Threshold.depart(id,d)
    if not d.closing and bit32.band(d.mask,2097153)==2097153 then
        local r=native("OBJECT::_GET_DOOR_OPEN_RATIO","u64->f32",id)
        if finite(r) and math.abs(r)>.04
            and pcall(N.call,"OBJECT::_REQUEST_SET_DOOR_FLAGS","u64,b,i32,i32,i32->",id,true,0,0,1) then
            d.mask-=1
            d.closing=d.age+1.8
        end
    end
    if d.closing and d.age<d.closing and native("OBJECT::_IS_LOCKED_DOOR","u64->b",id)==true then
        local r=native("OBJECT::_GET_DOOR_OPEN_RATIO","u64->f32",id)
        if finite(r) and math.abs(r)>.04 then return end
    end
    releaseKey(id)
end

local function updateKeys(dt)
    for id,d in pairs(keys) do
        d.age+=dt;d.scan-=dt
        if d.scan>0 then continue end
        d.scan=0.25
        local ok,x,y,z=Nav.player_coords()
        if not ok
            or (d.mask>1 and (vise.storage.get(storageKey)~=saved or native("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",d.ped)~=0))
            or native("VISE::_IS_MISSION_ACTIVE","->b")~=false or Veh.current_vehicle()
            or Helpers.player_ped()~=d.ped or native("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")~=false
            or native("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")~=false then
            releaseKey(id)
        elseif d.closing or not homes[d.site] or distance(x,y,z,d.anchor)>5 then
            Threshold.depart(id,d)
        elseif not d.reported and d.age>=1 then
            d.reported=true
            local ratio=native("OBJECT::_GET_DOOR_OPEN_RATIO","u64->f32",id)
            local state=native("OBJECT::_IS_LOCKED_DOOR","u64->b",id)
            vise.log(string.format("TC Key | %s %s locked=%s initial=%s ratio=%s",sites[d.site][1],id,
                tostring(state),tostring(d.before),tostring(ratio)))
            if state==true then releaseKey(id);retryDoor=1.5 end
        end
    end
end
-- Observed on Story 1.0.2.1. A request belongs to this script. Relinquish
-- only the bits we borrowed, including after a partial or rejected request.
local function ownerSwing(site,anchor,id,barred)
    id=id:lower()
    local ped=Helpers.player_ped()
    local measured=Threshold.measured(site,id)
    local locked=native("OBJECT::_IS_LOCKED_DOOR","u64->b",id)
    check(type(locked)=="boolean","Door state unavailable")
    local stuck=measured and native("OBJECT::_IS_STUCK_DOOR","u64->b",id)
    if barred then check(measured and type(stuck)=="boolean","Barred door") end
    if measured then check(native("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",ped)==0,"Wait for free roam") end
    local entry={site=site,anchor=anchor,ped=ped,age=0,scan=0.25,
        before=native("OBJECT::_GET_DOOR_OPEN_RATIO","u64->f32",id),
        mask=keys[id] and keys[id].mask or 0}
    keys[id]=entry
    local function request(mask)
        entry.mask=bit32.bor(entry.mask,mask)
        return pcall(N.call,"OBJECT::_REQUEST_SET_DOOR_FLAGS","u64,b,i32,i32,i32->",id,true,entry.mask,0,0)
    end
    local LOCK,BAR,STUCK=1,1024,2097152
    local want=(locked and LOCK or 0)+(barred and BAR or 0)+(stuck and STUCK or 0)
    -- On a fresh visit the cabin's two leaves can stream in unbarred,
    -- then gain a bar after the first swing. Hold only for this visit.
    if site==22 and measured and type(stuck)=="boolean" then want=bit32.bor(want,BAR) end
    if want~=0 then
        local sent=request(want)
        -- A stuck leaf can reveal an additional bar only after the first request.
        if sent and stuck and not barred and native("OBJECT::_IS_BARRED_DOOR","u64->b",id)==true then
            sent=request(BAR)
        end
        if not sent or native("OBJECT::_IS_LOCKED_DOOR","u64->b",id)~=false
            or (measured and native("OBJECT::_IS_BARRED_DOOR","u64->b",id)~=false)
            or (stuck and native("OBJECT::_IS_STUCK_DOOR","u64->b",id)~=false) then
            releaseKey(id)
            error((barred or stuck) and "Barred door" or "Door did not unlock",0)
        end
        vise.log("TC Key | "..sites[site][1].." "..id.." owner mask="..entry.mask)
    end
    if finite(entry.before) and math.abs(entry.before)>0.30 then return end
    if not pcall(N.call,"OBJECT::_START_DOOR_SWING_AWAY_FROM_PLAYER","u64,f32,b->",id,1.0,false) then
        releaseKey(id)
        error("Door request failed",0)
    end
    vise.log("TC Key | swing requested "..id)
end
local function openDoor(site,anchor,inspect)
    check(homes[site] and sites[site].doors and table.find(sites[site].doors,anchor),"Not an owned door")
    check(vise.storage.get(storageKey)==saved and eligible(Helpers.player_ped()),"Check ownership and free roam")
    check(native("VISE::_IS_MISSION_ACTIVE","->b")==false,"Story mission in progress")
    local x,y,z=location()
    check(distance(x,y,z,anchor)<=2.3,"Move closer to the door")
    local ped=Helpers.player_ped()
    check(native("STREAMING::IS_LOAD_SCENE_ACTIVE","->b")==false
        and native("ENTITY::HAS_COLLISION_LOADED_AROUND_ENTITY","h->b",ped)==true
        and native("ENTITY::IS_ENTITY_WAITING_FOR_WORLD_COLLISION","h->b",ped)==false,"Wait for the doorway to load")
    local set=native("ITEMSETS::CREATE_ITEMSET","b->i32",true)
    check(set and set>=0,"No object query available")
    local ok,why=pcall(function()
        check(native("ITEMSETS::IS_ITEMSET_VALID","i32->b",set),"Object set unavailable")
        local n=native("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",anchor[2],anchor[3],anchor[4],1.8,set,3)
        check(n and n>0,"No door streamed here")
        for j=0,math.min(n,24)-1 do
            local k=itemIndex(set,j)
            local obj=k and native("MISC::_GET_OBJECT_FROM_INDEXED_ITEM","i32->h",k)
            if obj and N.handle_valid(obj) and native("ENTITY::IS_ENTITY_AN_OBJECT","h->b",obj)==true and native("OBJECT::_IS_PROP_A_DOOR","h->b",obj)==true then
                local id=native("OBJECT::_GET_DOOR_FROM_ENTITY","h->u64",obj)
                if type(id)=="string" and id:lower()==anchor[1] then
                    check(native("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",obj)==false,"Mission door protected")
                    check(native("MISC::_IS_SAVE_IN_PROGRESS","->b")==false,"Wait for save to finish")
                    local barred=native("OBJECT::_IS_BARRED_DOOR","u64->b",id)
                    check(type(barred)=="boolean","Door state unavailable")
                    if inspect then return end
                    ownerSwing(site,anchor,id,barred)
                    return
                end
            end
        end
        error("No matching door at this position",0)
    end)
    native("ITEMSETS::DESTROY_ITEMSET","i32->",set)
    if not ok then error(why,0) end
end
-- Only documented pairs with both live leaves within normal reach.
local companions={
    ["0x12157e7c51ad399b"]="0xf0151182d851f5fd",
    ["0x40e6500e46dcabe2"]="0xbd6d0756f5094ce1",
    ["0xfa3329dcaa69e715"]="0x7f6b1ebd52355dce",
    ["0x5d929fa9a0b251f5"]="0x3c7aebe084eddf4b",
    ["0x06f6f66092d80c42"]="0x42c808d1a4924da9",
    ["0x987c336badc8f29f"]="0x88ad393149ae2622",
}
do
    for left,right in pairs(table.clone(companions)) do companions[right]=left end
end
local function openPair(i,d,x,y,z)
    local other=companions[d[1]]
    if not other or keys[other] then return end
    for _,a in ipairs(sites[i].doors) do
        if a[1]==other and distance(x,y,z,a)<=2.3 then
            local ok,why=pcall(openDoor,i,a)
            if not ok then vise.log("TC Key | other leaf skipped / "..tostring(why)) end
            return
        end
    end
end
-- Only measured ground-floor thresholds qualify for the optional owner crossing.
-- The crossing itself does not change door flags.
do
    -- center, inward normal, outside and inside offsets, accepted live IDs
    local entries={
        [13]={-1000.62,1070.27,1,0,-1.30,1.30,"0x40b48587b3137644"},
        [14]={-778.15,1471.07,.765,.643,-1.30,1.30,"0xf3e8f40ddd459755"},
        [15]={-6660.305,-262.838,.608,.79,-1.30,.95,"0x40e6500e46dcabe2","0xbd6d0756f5094ce1"},
        [16]={593.286,377.835,-.874,-.485,-1.30,1.30,"0x7f6b1ebd52355dce","0xfa3329dcaa69e715"},
        [17]={539.575,2219.31,.06,-.998,-1.30,1.30,"0x5d929fa9a0b251f5","0x3c7aebe084eddf4b"},
        [22]={-1957.95,7045.915,.463,-.886,-1.30,1.65,"0x06f6f66092d80c42","0x42c808d1a4924da9"},
        [24]={-2583.59,4245.52,.866,-.5,-.95,1.30,"0x08134dac18100bbc"},
        [25]={-1874.375,-2073.785,.80,.60,-1.30,.95,"0x88ad393149ae2622","0x987c336badc8f29f"}
    }
    function Threshold.measured(i,id)
        local a=entries[i]
        return a~=nil and (id==a[7] or id==a[8])
    end
    local blocked,trip
    function Threshold.failed(d,reason)
        blocked=reason=="Barred door" and d or nil
    end
    local function closed(d)
        local r=native("OBJECT::_GET_DOOR_OPEN_RATIO","u64->f32",d[1])
        return finite(r) and math.abs(r)<.15
    end
    local function safe(p)
        return native("VISE::_IS_MISSION_ACTIVE","->b")==false
            and native("MISC::_IS_SAVE_IN_PROGRESS","->b")==false
            and native("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",p)==0
    end
    function Threshold.action(i,d,p,x,y,z)
        local a=entries[i]
        if not a or (d[1]~=a[7] and d[1]~=a[8]) or math.abs(z-d[4])>.75 then return end
        local held=keys[d[1]]
        if not ((blocked==d and lastDoor==d) or (held and held.age>=1 and held.ped==p)) then return end
        if not safe(p) or not closed(d) then return end
        local other=companions[d[1]]
        if other and keys[other] and not closed(keys[other].anchor) then return end
        local dx,dy=x-a[1],y-a[2]
        if math.abs(dy*a[3]-dx*a[4])>(a[8] and 1.75 or 1.2) then return end
        local side=dx*a[3]+dy*a[4]
        local id=native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p)
        if id==0 and side<-.08 then return "enterHome" end
        if id and id>0 and side>.08 then return "exitHome" end
    end
    local function clear(at)
        return nearby(at,1,.65)==0 and nearby(at,2,1.2)==0 and nearby(at,3,.55)==0
    end
    function Threshold.cross(i,d,p,kind)
        local x,y,z=location()
        check(Threshold.action(i,d,p,x,y,z)==kind,"Check the front door")
        openDoor(i,d,true)
        local entering=kind=="enterHome"
        local a=entries[i]
        local offset=entering and a[6] or a[5]
        local tx,ty=a[1]+offset*a[3],a[2]+offset*a[4]
        local f=exactFloor(tx,ty,d[4])
        check(f and math.abs(f+.95-d[4])<.52,"Wait for the landing to load")
        local tz=f+.95
        local id=native("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",tx,ty,tz)
        local roomID=entering and id or native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p)
        check(id and (entering and id>0 or not entering and id==0) and roomID and roomID>0
            and House.matches(i,roomID) and native("INTERIOR::IS_INTERIOR_READY","i32->b",roomID),"Wait for the right interior")
        check(clear({tx,ty,tz}),"Doorway occupied")
        check(Helpers.teleport_entity(p,tx,ty,tz,math.atan2(x-tx,ty-y)),"Cannot cross this threshold")
        trip={p=p,site=i,kind=kind,from={x,y,z},to={"key",tx,ty,tz},id=id,t=0}
    end
    -- Movement axes follow the gameplay camera, not the ped's current facing.
    -- Require both to point into the door so looking at it is never enough.
    local moveLR,moveUD=vise.joaat("INPUT_MOVE_LR"),vise.joaat("INPUT_MOVE_UD")
    local elapsed,nextPrime,rest=0,0,0
    local intent,pending
    function Threshold.clear()
        intent,pending=nil,nil
    end
    function Threshold.advance(dt)
        elapsed+=dt
        if pending and elapsed>pending.untilTime then
            pending=nil
            say("Doorway still loading. Try again.")
        end
    end
    function Threshold.prime(i)
        if elapsed<nextPrime or not entries[i] then return end
        nextPrime=elapsed+.32
        local a=entries[i]
        local z=sites[i].roomPoint[3]
        for k=5,6 do
            native("STREAMING::REQUEST_COLLISION_AT_COORD","v3->",a[1]+a[3]*a[k],a[2]+a[4]*a[k],z)
        end
    end
    local function forward(p,a,sign)
        local lr=native("PAD::GET_CONTROL_NORMAL","i32,u32->f32",0,moveLR)
        local ud=native("PAD::GET_CONTROL_NORMAL","i32,u32->f32",0,moveUD)
        if not finite(lr) or not finite(ud) or lr*lr+ud*ud<.25 then return false end
        local _,_,yaw=native("CAMERA::GET_GAMEPLAY_CAM_ROT","i32->v3",2)
        local fx,fy=native("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",p)
        if not finite(yaw) or not finite(fx) or not finite(fy) then return false end
        local x=lr*math.cos(yaw)+ud*math.sin(yaw)
        local y=lr*math.sin(yaw)-ud*math.cos(yaw)
        return (x*a[3]+y*a[4])*sign>.78*math.sqrt(lr*lr+ud*ud)
            and (fx*a[3]+fy*a[4])*sign>.65
    end
    local function loading(msg)
        return msg=="Wait for the right interior" or msg=="Wait for the landing to load" or msg=="Wait for the doorway to load"
    end
    local function attempt(i,d,p,kind,auto)
        local ok,msg=pcall(Threshold.cross,i,d,p,kind)
        if ok then
            Threshold.clear()
            rest=elapsed+1.15
            Threshold.waitRelease=true
            vise.log("TC Key | "..(auto and "walk assist " or "manual ")..i.." "..kind)
            return true
        end
        if loading(msg) then return false end
        Threshold.clear()
        rest=elapsed+.7
        if not auto then say(tostring(msg)) end
        return false
    end
    function Threshold.use(i,d,p,kind)
        local x,y,z=location()
        pending={i=i,d=d,p=p,kind=kind,x=x,y=y,z=z,untilTime=elapsed+2.4}
        if not attempt(i,d,p,kind,false) and pending then
            say("Waiting for the doorway…")
        end
    end
    function Threshold.assist(i,d,p,kind,x,y,z)
        local a=entries[i]
        local q=pending
        if q then
            if q.p~=p or q.i~=i or q.d~=d or q.kind~=kind or (x-q.x)^2+(y-q.y)^2+(z-q.z)^2>.36 then
                Threshold.clear()
                return false
            end
            return attempt(i,d,p,kind,false)
        end
        if trip or elapsed<rest or not a then intent=nil;return false end
        local dx,dy=x-a[1],y-a[2]
        local sign=kind=="enterHome" and 1 or -1
        if math.abs(dx*a[4]-dy*a[3])>(a[8] and 1.05 or .76)
            or math.abs(dx*a[3]+dy*a[4])>1.72 or not forward(p,a,sign) then
            intent=nil;return false
        end
        if not intent or intent.i~=i or intent.p~=p or intent.kind~=kind or elapsed-intent.last>.27 then
            intent={i=i,p=p,kind=kind,start=elapsed,last=elapsed}
            return false
        end
        intent.last=elapsed
        if elapsed-intent.start<.24 then return false end
        return attempt(i,d,p,kind,true)
    end
    function Threshold.walkOut(i,d,p)
        local s=sites[i]
        local a=s.porch
        check(a and safe(p) and House.matches(i,native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p)),"Stand inside the entrance")
        openDoor(i,d,true)
        local swing=native("OBJECT::_GET_DOOR_OPEN_RATIO","u64->f32",d[1])
        check(finite(swing) and math.abs(swing)>.55 and native("OBJECT::_IS_LOCKED_DOOR","u64->b",d[1])==false,"Wait for the door to open")
        local f=exactFloor(a[2],a[3],a[4])
        check(f and math.abs(f+.95-a[4])<.35 and native("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",a[2],a[3],f+.95)==0,"Wait for the porch to load")
        check(clear({a[2],a[3],f+.95}),"Porch occupied")
        N.call("TASK::TASK_GO_TO_COORD_ANY_MEANS","h,v3,f32,h,b,u32,f32->",p,a[2],a[3],f+.95,1.5,string.rep(string.char(0),16),false,0,0)
    end
    function Threshold.porch(i,d,p)
        if not sites[i].porch or not keys[d[1]] or not safe(p) then return false end
        local r=native("OBJECT::_GET_DOOR_OPEN_RATIO","u64->f32",d[1])
        return finite(r) and math.abs(r)>.55 and House.matches(i,native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p))
    end
    function Threshold.watch(dt)
        local a=trip
        if not a then return end
        a.t+=dt
        if a.t<.30 then return end
        trip=nil
        local ok,x,y,z=Nav.player_coords()
        if not ok or not eligible(a.p) or not safe(a.p) or not homes[a.site] or distance(x,y,z,a.to)>4 then return end
        local id=native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",a.p)
        if id==a.id and math.abs(z-a.to[4])<.85 then
            vise.log("TC Key | verified "..sites[a.site][1].." "..a.kind.." interior="..tostring(id))
        elseif a.t<.85 then
            trip=a
        else
            local b=a.from
            if clear(b) and exactFloor(b[1],b[2],b[3]) then Helpers.teleport_entity(a.p,b[1],b[2],b[3]) end
            vise.log("TC Key | landing failed "..sites[a.site][1])
            say("Could not verify the doorway")
        end
    end
end
local ttl=0
local function world(dt,paused)
    Threshold.advance(dt)
    scanIn-=dt;quiet-=dt;ttl-=dt;retryDoor-=dt
    if paused or quiet>0 then
        Threshold.clear()
        if paused then review=nil end
        clearInteraction()
        return
    end
    if ttl<=0 then review=nil end
    if (review or Threshold.waitRelease) and not interaction and (vise.input.pad_is_down("Y") or vise.input.is_key_down(70)) then return end
    Threshold.waitRelease=nil
    local pressed=interaction and Prompt.pressed(interaction.id)
    if not pressed and scanIn>0 then return end
    scanIn=interaction and 0.12 or 0.35
    if not homes then refresh() end
    local ok,x,y,z=Nav.player_coords()
    local kind,i,where,label
    if ok then
        kind,i,where,label=Work.target(x,y,z)
        if not kind then kind,i,where,label=target(x,y,z) end
    end
    local p=kind and Helpers.player_ped()
    if not kind or (kind=="work" and not standing(p)) or (kind~="work" and not eligible(p)) then
        clearInteraction();review=nil
        Threshold.clear()
        if not kind then lastDoor=nil;retryDoor=0 end
        return
    end
    if kind=="door" then
        if native("STREAMING::IS_LOAD_SCENE_ACTIVE","->b")~=false then
            Threshold.clear();clearInteraction();lastDoor=nil;return
        end
        local action=Threshold.action(i,where,p,x,y,z)
        if action then
            if not pressed and Threshold.assist(i,where,p,action,x,y,z) then
                clearInteraction();quiet=.65;return
            end
            kind=action
            label=action=="enterHome" and "USE KEY / ENTER" or "USE KEY / EXIT"
        else
            Threshold.clear()
            if Threshold.porch(i,where,p) then kind="walkOut";label="WALK OUTSIDE" end
        end
    else Threshold.clear() end
    if kind=="door" then
        clearInteraction();review=nil
        scanIn=0.12
        if retryDoor>0 and lastDoor==where then return end
        local held=keys[where[1]]
        if held and held.age<1 then return end
        if held and lastDoor==where and native("OBJECT::_IS_LOCKED_DOOR","u64->b",where[1])==false then
            retryDoor=0.8
            return
        end
        lastDoor=where
        local pass,reason=pcall(openDoor,i,where)
        Threshold.failed(where,reason)
        if pass then openPair(i,where,x,y,z) end
        retryDoor=pass and 1.25 or 2.5
        if not pass then vise.log("TC Key | "..sites[i][1].." skipped: "..tostring(reason)) end
        return
    end
    if review and (review~=i or kind~="confirm") then review=nil end
    if interaction and (interaction.anchor~=where or interaction.kind~=kind or interaction.ped~=p or not Prompt.exists(interaction.id)) then
        if not clearInteraction() then return end
        pressed=false
    end
    if pressed then
        if not clearInteraction() then return end
        quiet=1.2
        check(vise.storage.get(storageKey)==saved,"Ownership changed. Reopen Properties.")
        if kind=="work" then
            Work.interact(where)
        elseif kind=="review" then
            refresh()
            check(Bank.account,"BuckMe unavailable")
            check(balance>=sites[i][5],"Insufficient BuckMe funds")
            review=i;ttl=8
            say("Press again to pay from BuckMe. Walk away to cancel.")
        elseif kind=="confirm" then
            review=nil
            buySite(i)
        elseif kind=="enterHome" or kind=="exitHome" then
            quiet=0;scanIn=.12
            Threshold.use(i,where,p,kind);if Threshold.waitRelease then quiet=1.2 end
        elseif kind=="walkOut" then Threshold.walkOut(i,where,p)
        elseif kind=="home" then House.open("root") else openFloors(kind=="down",p) end
    elseif not interaction then
        local id,err=Prompt.on(p,label,0,0,0.7)
        if id and not err then
            interaction={id=id,anchor=where,kind=kind,ped=p}
            vise.log("TC Estate | world prompt "..label)
        else
            if id then Prompt.remove(id) end
            quiet=5
            vise.log("TC Estate | interaction unavailable "..tostring(err))
        end
    end
end

-- Register persistent tile names, not stock app replacements.
local bridge=vise.gameui
local phone=bridge.phone
local function tile(id,title,accent,bg)
    local app=Phone.create_app({id="tc_"..id,title=title,theme={accent=accent,header_bg=bg}})
    return {key="tc_"..id,title=title,app=app,delay=0}
end
local H=tile("properties","Properties",{.32,1,.79,1},{.03,.25,.23,1})
local G=tile("motors","Motors",{1,.62,.32,1},{.33,.115,.09,1})
local W=tile("work","Work",{1,.9,.4,1},{.08,.14,.35,1})
local tiles={}
local current,active,rows=nil,nil,nil
local history={}
local pendingOpen,phoneVisible
local Store={hub=tile("work",phoneName,{1,1,1,1},{.08,.11,.19,1}),ryde=tile("ryde","RydeMe",{1,1,1,1},{.29,.12,.53,1})}
tiles[1]=Store.hub
local function nowMs() return vise.stats and vise.stats().uptime_ms or nil end
local function close()
    if Store.release then pcall(Store.release) end
    pendingOpen=nil
    if active then active.visible=false end
    active,rows,current=nil,nil,nil
    history={}
end
local function back()
    local previous=table.remove(history)
    if not previous then close();return end
    active.visible=false
    current,rows=previous.tile,previous.rows
    active=current.app
    active.visible=true
    active:set_rows(rows)
    active.selected=previous.pick
    if rows.rebuild then
        local n=active.selected
        rows.rebuild()
        if rows[n] and rows[n].action then active.selected=n end
    end
end
local function page(options,title,replace)
    local items={title=title,replace=replace==true}
    if current==H then items.skin=1
    elseif current==G then items.skin=2
    elseif current==Store.ryde then items.skin=4
    elseif current==W then
        local parent=rows and rows.skin
        if title=="Careers" then items.skin=3
        elseif title=="Businesses" then items.skin=5
        elseif title=="Money" then items.skin=6
        elseif title=="RydeMe shifts" or title=="Current ride" then items.skin=4
        elseif parent and parent>=3 then items.skin=parent
        else items.skin=3 end
    end
    for i,r in ipairs(options) do
        items[i]={kind=r[2] and "action" or "info",label=r[1],action=r[2],detail=r[3],tag=r[4],art=r[5],photoId=r[6]}
    end
    if active then active.visible=false end
    active=current.app
    active.visible=true
    active.selected=1
    active:set_rows(items)
    rows=items
end
local function pick()
    local row=rows[active.selected]
    if not row or not row.action then return end
    local old={tile=current,rows=rows,pick=active.selected}
    if row.label=="Cancel" or row.label=="Back" then back();return end
    row.action()
    if rows and rows.stay then rows.stay=nil;return end
    if old.rows==rows then close();return end
    if not rows.replace and row.label~="Next" and row.label~="Previous" then
        table.insert(history,old)
        if #history>12 then table.remove(history,1) end
    end
end
local function register(t)
    if not t.pic then
        local img,reason=bridge.picture_load(t.key..".png",t.key.."_icon")
        if type(img)~="string" and type(img)~="number" then return reason or "picture unavailable" end
        t.pic=img
    end
    local id,why=phone.app_add(t.key,t.title,t.pic)
    if type(id)~="number" then return why or "waiting for home grid" end
    t.id=id
    vise.log("TC Phone | registered "..t.title.." "..id)
end
local function poll(dt)
    local launch=nil
    for _,t in ipairs(tiles) do
        if not t.id then
            t.delay-=dt
            if t.delay<=0 then
                t.delay=2
                local ok,why=pcall(register,t)
                if (not ok or why) and why~=t.reason then
                    vise.log("TC Phone | "..t.title.." "..tostring(why))
                    t.reason=why
                end
            end
        end
        if t.id then
            local ok,event,why=pcall(phone.app_poll,t.id)
            if ok and event==t.id then launch=t
            elseif not ok or why=="not_found" then
                if active then close() end
                t.id=nil
                t.delay=1
            end
        end
    end
    return launch
end
local function ask(label,fn,name,delta)
    local opts={{"Cancel",function() end,"Keep current balance"}}
    if name then table.insert(opts,{name,nil,delta and delta~=0 and ("BuckMe after "..cash(balance+delta)) or nil}) end
    table.insert(opts,{label,fn})
    page(opts,"Review order")
end
Work=require("tc_work").new({
    performance=function(r,p) Store.performance(r,p) end,
    money=function() Store.money() end,goalRow=function(key) return Store.goalRow(key) end,
    controls=function() return Store.controls() end,nav=Nav,flow=require("mission_flow"),bank=Bank,check=check,native=native,say=say,
    scene=Helpers,vehicle=Veh.current_vehicle,ped=Helpers.player_ped,standing=standing,refresh=refresh,balance=function() return balance end,
    findPed=House.findPed,exists=exists,floor=exactFloor,nearby=nearby,model=Helpers.model_hash64,
    page=page,ask=ask,cash=cash,locker=House.locker,
    bayCheck=function(b,hash)
        check(not delivery and native("MISC::_IS_SAVE_IN_PROGRESS","->b")==false,"Wait for your delivery or save")
        check(native("INTERIOR::GET_INTERIOR_FROM_COLLISION","v3->i32",b[1],b[2],b[3]+.85)==0,"Use outdoor parking")
        freeBay(b)
        -- A fleet request can only match a new vehicle within 1 m of a
        -- cleared bay. Ignore traffic at unrelated intersections.
        local count,other=nearby(b,2,18,hash)
        check(count<16 and not other,"Matching car near this bay or busy area")
    end
})
local function browse(items,index,build,title,config)
    local options={}
    for j=index,math.min(#items,index+5) do table.insert(options,build(items[j],j)) end
    if index>1 then table.insert(options,{"Previous",function() browse(items,index-6,build,title,config) end}) end
    if index+6<=#items then table.insert(options,{"Next",function() browse(items,index+6,build,title,config) end}) end
    if #items==0 then table.insert(options,{"Nothing here yet",nil,"Try another selection"}) end
    table.insert(options,{"Back",function() end})
    page(options,title.."  "..math.ceil(index/6).."/"..math.max(1,math.ceil(#items/6)))
    if config then
        rows.order=config.order
        rows.change=config.change
        if config.rebuild then rows.rebuild=function() config.rebuild(index) end end
    end
end
local function favorite(k)
    return vise.storage.get("pin_"..k)=="1"
end
local function pinRow(k)
    return {favorite(k) and "Remove favorite" or "Save favorite",function()
        local value=favorite(k) and "0" or "1"
        check(vise.storage.set("pin_"..k,value)~=false and vise.storage.get("pin_"..k)==value,"Favorite not saved")
        rows[active.selected].label=value=="1" and "Remove favorite" or "Save favorite"
        rows.saved=value=="1"
        rows.stay=true
    end}
end
local properties,motors,garagePage,sitePage,carPage
-- A deck keeps the exact filtered result set. B returns to the originating card.
function Store.deck(items,index,open)
    local n=#items
    rows.position=index.." / "..n
    if n>1 then
        rows.change=function(d)
            local j=(index-1+d)%n+1
            open(items[j])
            Store.deck(items,j,open)
        end
    end
end
function Store.carArt(group)
    if group=="Sports Cars" or group=="Supercars" then return 1 end
    if group=="Muscle Cars" then return 3 end
    if group=="Coupes" or group=="Sedans" then return 2 end
    return 4
end
function Store.siteArt(i)
    if sites[i].permit then return 5 end
    if i==6 or i==13 then return 3 end
    if i<13 then return 4 end
    if i>=15 and i<=17 then return 1 end
    return 2
end
-- One account link, one collection link, then two rows of three shortcuts.
function Store.grid(action)
    local i=active.selected
    if action==2 then
        active.selected=i==1 and 8 or (i==2 and 1 or (i<6 and 2 or i-3))
    elseif action==3 then
        active.selected=i<=2 and i+1 or (i<6 and i+3 or 1)
    elseif i>=3 then
        local start=i<6 and 3 or 6
        active.selected=start+(i-start+(action==5 and -1 or 1))%3
    end
end
function Store.front()
    local owned,vehicles,free=0,0,0
    local slots=ledger(homes,garage)
    for _,n in pairs(slots) do owned+=1;free+=n end
    for _ in pairs(garage) do vehicles+=1 end
    rows.front=true
    rows.summary=current==H and owned.." owned / "..free.." free spaces" or vehicles.." registered / "..free.." free spaces"
end
local function chooseSite(car)
    local ids={}
    local slots=ledger(homes,garage)
    for i=1,#sites do if slots[i] and slots[i]>0 and garage[car[1]]~=i then table.insert(ids,i) end end
    check(#ids>0,"Buy a property with free space first in Properties")
    browse(ids,1,function(i)
        return {sites[i][1],function()
            local owned=garage[car[1]]
            ask(owned and "Transfer here" or "Buy for "..cash(car[4]),function() assign(car[1],i) end,
                car[2].." / "..sites[i][1],owned and 0 or -car[4])
        end,slots[i].." spaces free"}
    end,"Select garage")
end
carPage=function(car)
    current=G
    local model=car[1]
    local site=garage[model]
    local opts={{car[2],nil,car[3].."  /  Speed "..car[5]}}
    local needBay=not site
    if needBay then
        for _,n in pairs(ledger(homes,garage)) do
            if n>0 then needBay=false;break end
        end
    end
    if not site and not Bank.account then
        table.insert(opts,{"BuckMe offline",nil,"Try again later"})
    elseif needBay and not homes[26] then
        local price=car[4]+sites[26][5]
        table.insert(opts,{"Belville parking / "..cash(sites[26][5]),function() sitePage(26) end,
            cash(price).." with car / Bought separately"})
        table.insert(opts,{"Other parking",function() properties() end,"Browse in Properties"})
    elseif needBay then
        table.insert(opts,{"Parking full",properties,"Free a space or buy more parking"})
    elseif not site and car[4]>balance then
        table.insert(opts,{"Short "..cash(car[4]-balance),nil,"Save this car for later"})
    elseif not site then
        table.insert(opts,{"Choose garage",function() chooseSite(car) end,cash(car[4])})
    else
        table.insert(opts,{sites[site][1],function() sitePage(site) end,homes[site][1] and "Delivery bay set" or "Mark a delivery bay here"})
        table.insert(opts,{"Deliver to marked spot",function() dispatch(model) end,"On foot, 6-40 m away"})
        table.insert(opts,{"Route to garage",function() route(site) end})
        table.insert(opts,{"Locate delivered car",function()
            local carHandle=live[model]
            check(exists(carHandle,vehicleHash(model)),"No active delivery")
            local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",carHandle,true)
            check(x and Nav.set_waypoint(x,y,z),"Could not locate car")
        end})
        table.insert(opts,{"Transfer registration",function() chooseSite(car) end})
        Bank.returnRow(opts,"car_"..model,"Return registration",function()
            local amount=Bank.refund("car_"..model)
            ask(amount>0 and "Refund "..cash(amount) or "Remove without refund",function()
                commit(function(_,g) g[model]=nil end)
            end,car[2],amount)
        end)
    end
    if not site and Bank.account then table.insert(opts,Store.goalRow("car_"..model)) end
    table.insert(opts,pinRow("car_"..model))
    table.insert(opts,{"Back",function() end})
    page(opts,site and "My garage" or "Vehicle details")
    rows.photoId="car_"..car[1]
    rows.art=Store.carArt(car[3])
    rows.product=site and "REGISTERED" or cash(car[4])
    rows.saved=favorite("car_"..model)
    rows.spec=site and sites[site][1] or needBay and "Need parking" or (balance>=car[4] and "Within budget" or "Over budget")
end
local function results(title,match,sortPrice,mode,index)
    current=G
    local list={}
    mode=mode or (sortPrice and 2 or 1)
    local modes=title=="My garage" and 3 or 4
    for _,c in ipairs(cars) do
        if match(c) and (mode~=4 or (c[4]<=balance and not garage[c[1]])) then table.insert(list,c) end
    end
    if mode~=1 then
        table.sort(list,function(a,b)
            if mode==3 then
                if a[5]~=b[5] then return a[5]>b[5] end
            elseif a[4]~=b[4] then return a[4]<b[4] end
            return a[2]<b[2]
        end)
    end
    local cfg={order=({"Catalog","Price","Speed","Affordable"})[mode]}
    cfg.change=function(d) results(title,match,sortPrice,(mode-1+d)%modes+1) end
    if title=="Favorites" then cfg.rebuild=function(j) results(title,match,sortPrice,mode,j) end end
    browse(list,math.min(index or 1,math.floor(math.max(#list-1,0)/6)*6+1),function(c,j)
        return {c[2],function() carPage(c);Store.deck(list,j,carPage) end,
            c[3].."  /  Speed "..c[5],garage[c[1]] and "Owned" or cash(c[4]),Store.carArt(c[3]),"car_"..c[1]}
    end,title,cfg)
end
garagePage=function(site)
    results("My garage",function(c) return garage[c[1]] and (not site or garage[c[1]]==site) end)
end
local function brand(c) return string.match(string.gsub(c[2],"^'%d+ ",""),"^%S+") end
local brands,seen={},{}
for _,c in ipairs(cars) do
    local b=brand(c)
    if not seen[b] then table.insert(brands,b);seen[b]=true end
end
table.sort(brands)
local function byBrand()
    browse(brands,1,function(b)
        return {b,function() results(b,function(c) return brand(c)==b end) end}
    end,"Manufacturers")
end
local function byClass()
    browse(classes,1,function(g)
        return {g,function() results(g,function(c) return c[3]==g end) end,#catalog[g].." vehicles"}
    end,"Categories")
end
local function budget()
    local opts={}
    for _,cap in ipairs({balance,10000,25000,50000,100000}) do
        local n=cap
        table.insert(opts,{#opts==0 and "Within my balance" or "Up to "..cash(n),function()
            results("Affordable",function(c) return not garage[c[1]] and c[4]<=n end,true)
        end,#opts==0 and cash(n) or nil})
    end
    page(opts,"Price limit")
end
local letters="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789- "
local function search(query,pos)
    local function match(c)
        return string.find(string.upper(c[1].." "..c[2]),query,1,true)~=nil
    end
    local count=0
    for _,c in ipairs(cars) do if match(c) then count+=1 end end
    local letter=letters:sub(pos,pos)
    local function redraw(q,p)
        search(q,p)
        rows.replace=true
    end
    page({{query=="" and "Name or model ID" or query,nil,count.." matches"},
          {"<   "..(letter==" " and "SPACE" or letter).."   >",function()
              redraw((query..letter):sub(1,24),1)
          end,"Left / right, A adds letter"},
          {"View matches",function() results("Matches",match) end},
          {"Delete last",function() redraw(query:sub(1,-2),pos) end},
          {"Clear",function() redraw("",1) end}},"Search")
    rows.cycle=function(d) redraw(query,(pos-1+d)%#letters+1) end
end
motors=function()
    current=G
    page({{"My garage",function() garagePage(nil) end,"Delivery and transfers"},
          {"Shop all",function() results("All cars",function() return true end,true) end,#cars.." cars, low to high"},
          {"Manufacturers",byBrand,#brands.." makes"},
          {"Categories",byClass,#classes.." classes"},
          {"Price limit",budget},{"Search",function() search("",1) end,"By name or model ID"},
          {"Favorites",function() results("Favorites",function(c) return favorite("car_"..c[1]) end) end},
          {"Properties",properties,"Find more parking"}},"Auto market")
    Store.front()
end
local function kind(i)
    if sites[i].permit then return "Outdoor permit / one vehicle" end
    if i==6 then return "Apartment / test lift" end
    if i>=13 then return #sites[i].doors>0 and "Walk-up entry" or "Game doors only" end
    if i>6 then return "Garage only" end
    return "Parking / no home entry"
end
sitePage=function(i)
    current=H
    local s=sites[i]
    local free=ledger(homes,garage)
    local opts={{s[1],nil,kind(i)},{s.permit and "Route to lot" or "Route to entrance",function()
        local dest=s.approach or s.porch or s;check(Nav.set_waypoint(dest[2],dest[3],dest[4]),"GPS unavailable")
        say("GPS: "..s[1])
    end,s.permit and "Mark one clear bay within 25 m" or s[6].." parking spaces"}}
    if s.permit then
        table.insert(opts,{"One-time permit",nil,"Refundable when empty / No repairs"})
    end
    if i==17 and not homes[i] then
        table.insert(opts,{"Route to sale point",function()
            check(Nav.set_waypoint(s.sign[2],s.sign[3],s.sign[4]),"GPS unavailable")
            say("GPS: "..s[1].." sale point")
        end,"Buy on foot or below"})
    end
    if homes[i] then
        local upstairs=i==6 and atTower(location())
        if i==6 then table.insert(opts,{"Pegassi elevator",nil,upstairs and "Select Lobby to return" or "Choose My apartment on site"}) end
        if s[6]>0 then
            table.insert(opts,{"My cars",function() garagePage(i) end,free[i].." spaces free"})
            table.insert(opts,{homes[i][1] and "Change delivery spot" or "Mark delivery spot",function()
                ask("Use this clear outdoor spot",function() setBay(i) end)
            end,"Stand on clear pavement"})
            if homes[i][1] then table.insert(opts,{"Route to parking",function() route(i) end}) end
            if not s.permit then table.insert(opts,{"Repair current car",function() service(i) end}) end
        end
        if not upstairs then
            Bank.returnRow(opts,"site_"..i,s.permit and "Release permit" or "Release property",function()
                local amount=Bank.refund("site_"..i)
                ask(amount>0 and "Refund "..cash(amount) or "Release without refund",function()
                    releaseSite(i)
                end,s[1],amount)
            end,"Empty garage required")
        end
    elseif not Bank.account then
        table.insert(opts,{"BuckMe offline",nil,"Try again later"})
    elseif s[5]>balance then
        table.insert(opts,{"Short "..cash(s[5]-balance),nil,"Save this listing for later"})
    else
        table.insert(opts,{"Buy for "..cash(s[5]),function()
            ask("Confirm "..cash(s[5]),function() buySite(i) end,s[1],-s[5])
        end,kind(i)})
    end
    if not homes[i] and Bank.account then table.insert(opts,Store.goalRow("site_"..i)) end
    table.insert(opts,pinRow("property_"..i))
    table.insert(opts,{"Shop cars",motors})
    page(opts,homes[i] and "Owner services" or "Listing")
    rows.photoId="site_"..i
    rows.art=Store.siteArt(i)
    rows.product=homes[i] and "OWNED" or cash(s[5])
    rows.saved=favorite("property_"..i)
    rows.spec=s.permit and (homes[i] and (free[i]>0 and "Available" or "Occupied") or "One space") or homes[i] and free[i].." spaces free" or s[6].." spaces"
end
local function listings(mode,order,index)
    order=order or (mode=="Lowest price" and 2 or 1)
    local x,y,z=location()
    local ids={}
    for i in ipairs(sites) do
        if (mode=="Homes" and i>=13 and not sites[i].permit) or (mode=="My properties" and homes[i]) or (mode=="Favorites" and favorite("property_"..i))
            or (mode=="For sale" and not homes[i]) or (mode=="Lowest price" and not homes[i] and sites[i][5]<=balance)
            or (mode=="Parking" and sites[i][6]>0 and not homes[i]) or mode=="Nearby" then table.insert(ids,i) end
    end
    table.sort(ids,function(a,b)
        if order==2 and sites[a][5]~=sites[b][5] then return sites[a][5]<sites[b][5] end
        if order==3 and sites[a][6]~=sites[b][6] then return sites[a][6]>sites[b][6] end
        return distance(x,y,z,sites[a])<distance(x,y,z,sites[b])
    end)
    local cfg={order=({"Distance","Price","Parking"})[order]}
    cfg.change=function(d) listings(mode,(order-1+d)%3+1) end
    if mode=="Favorites" then cfg.rebuild=function(j) listings(mode,order,j) end end
    browse(ids,math.min(index or 1,math.floor(math.max(#ids-1,0)/6)*6+1),function(i,j)
        local s=sites[i]
        return {s[1],function() sitePage(i);Store.deck(ids,j,sitePage) end,
            math.floor(distance(x,y,z,s)).." m  /  "..s[6]..(s[6]==1 and " space" or " spaces"),homes[i] and "Owned" or cash(s[5]),Store.siteArt(i),"site_"..i}
    end,mode,cfg)
end
properties=function()
    current=H
    local opts={}
    for _,v in ipairs({{"My properties","Keys, parking and repairs"},{"Homes","13 residential listings"},{"For sale","Browse available listings"},
        {"Nearby","Nearest first"},{"Lowest price","Within your balance"},{"Favorites","Saved listings"},{"Parking","Available with parking"}}) do
        local mode=v[1]
        table.insert(opts,{mode,function() listings(mode,mode=="Parking" and 3 or nil) end,v[2]})
    end
    table.insert(opts,{"Motors",motors,"Shop for cars"})
    page(opts,"Real estate")
    Store.front()
end

-- VISE assigns home slots by registration order. Keep one tile and draw
-- the entire launcher on the same handset target as its child apps.
-- Only a listing key is saved. The account and the existing ledgers remain authoritative.
do
    local function goal(id)
        local key="goal1_"..id
        local v=vise.storage.get(key)
        if v==nil or v=="" then return "" end
        check(type(v)=="string" and #v<=128,"Invalid goal record")
        return v
    end
    local function resolve(id,key)
        local i=tonumber(key:match("^site_(%d+)$") or "")
        local s=sites[i]
        if s then
            return {name=s[1],price=s[5],owned=homes[i]~=nil,note=s[6].." spaces",
                open=function() sitePage(i) end}
        end
        local model=key:match("^car_(.+)$")
        local c=byName[model]
        if c then
            local spaces=0
            for _,n in pairs(ledger(homes,garage)) do spaces+=n end
            local permit=not garage[model] and spaces==0 and not homes[26]
            return {name=c[2],price=c[4]+(permit and sites[26][5] or 0),owned=garage[model]~=nil,
                note=permit and "Includes parking permit" or spaces>0 and "Parking available" or "Need parking",
                open=function() carPage(c) end}
        end
        local j=tonumber(key:match("^biz_(%d+)$") or "")
        if j then return Work.goalBusiness(id,j) end
    end
    local function verify(id)
        check(id and Bank.account==id and Bank.owner()==id,"Reopen with the same account")
    end
    local function setGoal(id,old,key)
        verify(id)
        Bank.ready()
        check(goal(id)==old,"Goal changed. Reopen listing.")
        check(Bank.write("goal1_"..id,key),"Goal could not be verified")
    end
    function Store.goalRow(key)
        local id=Bank.account
        local old=goal(id)
        local function label()
            return old==key and "Stop tracking" or (old=="" and "Track goal" or "Replace goal")
        end
        local function detail()
            return old==key and "Tracking in Work / Money" or "Work / Money / No charge"
        end
        return {label(),function()
            local value=old==key and "" or key
            setGoal(id,old,value)
            old=value
            rows[active.selected].label=label()
            rows.stay=true
            rows[active.selected].detail=detail()
        end,detail()}
    end
    local function show(list,title)
        table.insert(list,{"Back",function() end})
        page(list,title)
    end
    local function income(m)
        local list={}
        for _,g in ipairs(m.groups) do
            local detail=cash(g.total)..(g.missing>0 and " / Incomplete" or "")
            table.insert(list,{g.name,function() show(table.clone(g.items),g.name) end,detail})
        end
        show(list,"Recorded income")
    end
    local function signed(n)
        return (n<0 and "-" or "+")..cash(math.abs(n))
    end
    local function duration(ds)
        local seconds=math.floor(ds/10+.5)
        return string.format("%d:%02d",math.floor(seconds/60),seconds%60)
    end
    -- Time-weighted completed work only. Collections and transfers are not wages.
    function Store.receiptRate(log)
        local paid,time,n=0,0,0
        for _,e in ipairs(log or {}) do
            local t=e.travel+e.wait+e.service
            if e.shift and t>0 then paid+=e.delta;time+=t;n+=1 end
        end
        return time>0 and math.floor(paid*600/time+.5) or nil,n
    end
    function Store.performance(r,p)
        verify(r.id)
        local rate,n=Store.receiptRate(Bank.activity(r.id))
        local cycles=math.min(p.stockRuns,p.safeRuns)
        local left=p.left
        local list={
            {"Prepaid net / min",nil,r.staff==0 and "Hire staff to start" or cash(math.floor(60*p.order/p.seconds+.5)).." while trading"},
            {"Your paid shifts / min",nil,rate and (cash(rate).." across "..n..(n==1 and " timed shift" or " timed shifts")) or "No timed receipts yet"},
            {"Trading time left",nil,cycles==0 and (r.staff==0 and "Hire staff" or p.safeRuns==0 and "Collect profit" or "Restock") or (duration(left*10).." / "..(p.stockRuns==p.safeRuns and "Collect and restock" or p.stockRuns<p.safeRuns and "Restock" or "Collect profit"))},
            {"Owner pickup",nil,cash(p.pickup).." after wages and stock"},
            {"Prepaid order",nil,cash(p.order).." after freight and stock"},
            {"Supply shift",nil,cash(math.floor(p.dispatch)).." after driver and stock"},
            {"Per 3 min at current staffing",nil,"Assumes room in the safe"},
            {"Current stock only",nil,"Incoming orders excluded"},
            {"Batches remaining",nil,r.staff==0 and "No staff" or (p.stockRuns.." in stock / "..p.safeRuns.." fit in safe")},
            {"Trading",nil,duration(p.trading*10).." this session"},
            {"Out of stock",nil,duration(p.empty*10)},
            {"Waiting for collection",nil,duration(p.full*10)},
            {"No staff",nil,duration(p.unstaffed*10)}}
        show(list,r.track.company)
    end
    function Store.rates(log)
        local groups,byLabel={},{}
        for _,e in ipairs(log) do
            local time=e.travel+e.wait+e.service
            if e.shift and time>0 then
                local g=byLabel[e.label]
                if not g then
                    g={name=e.label,n=0,total=0,travel=0,service=0,wait=0,time=0}
                    byLabel[e.label]=g
                    table.insert(groups,g)
                end
                g.n+=1;g.total+=e.delta;g.time+=time
                g.travel+=e.travel;g.service+=e.service;g.wait+=e.wait
            end
        end
        table.sort(groups,function(a,b) return a.total/a.time>b.total/b.time end)
        return groups
    end
    local function rates(id,log,gap)
        verify(id)
        local list={}
        for _,g in ipairs(Store.rates(log)) do
            local perMin=math.floor(g.total*600/g.time+.5)
            table.insert(list,{g.name,function()
                local detail={{"Completed shifts",nil,g.n.." / "..cash(g.total).." paid"},
                    {"Average per minute",nil,cash(perMin).." / "..duration(g.time).." total"},
                    {"Travel and approach",nil,duration(g.travel)},
                    {"Service and handoffs",nil,duration(g.service)},
                    {"Waiting",nil,duration(g.wait)}}
                if gap>0 and g.total>0 then
                    local count=math.ceil(gap*g.n/g.total)
                    table.insert(detail,{"To cover your goal",nil,"About "..count.." more at this average"})
                end
                show(detail,g.name)
            end,cash(perMin).." / min over "..g.n.." completed"})
        end
        if #list==0 then table.insert(list,{"No timed shifts yet",nil,"Finish a job to compare earnings"}) end
        show(list,"Recent shift rates")
    end
    local function activity(id,log)
        verify(id)
        local list={}
        if Bank.logGap==id then table.insert(list,{"History incomplete",nil,"A record could not be saved"}) end
        if not log then
            table.insert(list,{"History unavailable",nil,"Existing data left untouched"})
        elseif #log==0 then
            table.insert(list,{"No new transactions",nil,"New payments appear here"})
        else
            local incoming,outgoing,invoices=0,0,0
            for _,e in ipairs(log) do
                incoming+=math.max(0,e.delta)
                outgoing+=math.max(0,-e.delta)
                invoices+=e.bill
            end
            table.insert(list,{"Cash flow",function()
                show({{"BuckMe in",nil,cash(incoming).." incl. refunds and deposits"},
                    {"BuckMe out",nil,cash(outgoing)},
                    {"Net BuckMe change",nil,signed(incoming-outgoing)},
                    {"Paid from shop safes",nil,cash(invoices).." incl. driver wages"}},"Recent payments")
            end,signed(incoming-outgoing).." / "..#log.." transfers"})
            for _,e in ipairs(log) do
                table.insert(list,{e.label,function()
                    local detail={{"Before",nil,cash(e.after-e.delta)},{"BuckMe change",nil,signed(e.delta)},{"After",nil,cash(e.after)}}
                    if e.bill>0 then
                        table.insert(detail,{"Shop safe",nil,"-"..cash(e.bill).." incl. driver pay"})
                        table.insert(detail,{"Stock cost",nil,cash(e.bill-e.delta).." for 12 units"})
                    end
                    if e.shift then table.insert(detail,{"Shift duration",nil,duration(e.travel+e.service+e.wait)}) end
                    show(detail,e.label)
                end,signed(e.delta).." / Balance "..cash(e.after)})
            end
        end
        show(list,"Recent activity")
    end
    function Store.money()
        local id=Bank.account
        refresh()
        verify(id)
        current=W
        local m=Work.moneySummary(id)
        local key=goal(id)
        local target=resolve(id,key)
        local list={}
        local banner={title="Savings goal",note="Track a listing to see your progress"}
        if target then
            banner.title=target.name
            banner.price=target.price
            banner.owned=target.owned
            banner.note=target.owned and "Already owned" or target.note
            table.insert(list,{"View listing",function()
                verify(id)
                refresh()
                verify(id)
                target.open()
            end,cash(target.price).." / "..banner.note})
        elseif key~="" then
            banner.note=key:match("^biz_") and "Shop record needs review" or "Listing unavailable"
        else
            table.insert(list,{"Choose a goal",function()
                verify(id)
                show({{"Properties",properties},{"Motors",motors},{"Businesses",function()
                    verify(id)
                    Work.businessList(id)
                end}},"Track a listing")
            end,"Open a listing and select Track goal"})
        end
        table.insert(list,{"Recorded income",function() income(m) end,
            cash(m.total)..(m.missing>0 and " / Incomplete records" or " / Before expenses")})
        local partial=#m.unavailable>0 and " / Incomplete records"
        table.insert(list,{"Business safes",function()
            verify(id)
            local a={}
            local summary=Work.moneySummary(id)
            for _,r in ipairs(summary.shops) do
                local b=Work.goalBusiness(id,r.i)
                if b then table.insert(a,{b.name,function() verify(id);b.open() end,cash(r.safe).." / Collect at counter"})
                else table.insert(a,{r.track.company,nil,"Record needs review"}) end
            end
            for _,name in ipairs(summary.unavailable) do
                table.insert(a,{name,nil,"Record needs review"})
            end
            if #a==0 then table.insert(a,{"No businesses yet",nil,"Visit Work / Businesses"}) end
            show(a,"Business safes")
        end,cash(m.safe)..(partial or " / Outside BuckMe")})
        local house,vehicle=0,0
        for k,r in pairs(Bank.receipts) do
            if r.owner==id then
                if k:sub(1,5)=="site_" then house+=r.amount else vehicle+=r.amount end
            end
        end
        table.insert(list,{"Purchase receipts",function()
            show({{"Properties",nil,cash(house)},{"Motors",nil,cash(vehicle)},{"Businesses",nil,cash(m.fees)..(partial or "")},
                {"Current holdings only",nil,"Excludes upgrades and legacy assets"}},"Purchase receipts")
        end,cash(house+vehicle+m.fees)..(partial or " / This character")})
        local log=Bank.activity(id)
        local gap=target and not target.owned and math.max(0,target.price-balance) or 0
        table.insert(list,{"Recent activity",function() activity(id,log) end,
            log and "Last 32 for this character" or "History needs review"})
        table.insert(list,{"Shift rates",log and function() rates(id,log,gap) end or nil,
            log and "Pay per minute / Recent activity" or "History unavailable"})
        if key~="" then
            table.insert(list,{"Clear goal",function()
                setGoal(id,key,"")
                Store.money()
                rows.replace=true
            end,"No effect on purchases"})
        end
        table.insert(list,{"Who owns what?",function()
            verify(id)
            show({{"BuckMe",nil,"Shared balance for both characters"},
                {"Homes and cars",nil,"Both can use the collection"},
                {"Returns",nil,"Only the buyer can get a refund"},
                {"Business and job records",nil,"Tracked separately per character"},
                {"Goals and activity",nil,"Only this character is shown"}},"Ownership")
        end,"Shared money / Personal records"})
        show(list,"Money")
        rows.money=banner
        rows.rebuild=Store.money
    end
end
-- Follow the same entry checks as Work. During a shift, show its controls
-- instead of opening a second business or bypassing the active duty rules.
function Store.workShortcut(label)
    current=W
    Work.open()
    if rows and rows.title=="Careers" then
        for _,item in ipairs(rows) do
            if item.label==label and item.action then item.action();return end
        end
    end
end
function Store.home()
    current=Store.hub
    page({
        {"Properties",properties},
        {"Motors",motors},
        {"Work",function() current=W;Work.open() end},
        {"RydeMe",function() current=Store.ryde;Work.ryde() end},
        {"Businesses",function() Store.workShortcut("Businesses") end},
        {"Money",function() Store.workShortcut("Money") end}
    },Store.hub.title)
    rows.hub=true
end
function Store.jump(action)
    local n=active.selected-1
    if action==2 or action==3 then n=(n+3)%6
    else n=n-n%3+(n%3+(action==5 and 2 or 1))%3 end
    active.selected=n+1
end
-- The display belongs to the handset. No app draw calls in the HUD callback.
do
    local D=require("ui_kit_draw")
    local screen,pendingCleanup
    local white={255,255,255,1}
    local function time()
        local h=native("CLOCK::GET_CLOCK_HOURS","->i32")
        local m=native("CLOCK::GET_CLOCK_MINUTES","->i32")
        if not h or not m then return "" end
        return string.format("%d:%02d %s",(h+11)%12+1,m,h<12 and "am" or "pm")
    end
    -- Folder artwork, app branding and catalog are each cached once.
    local photos,marks,folder
    local indexOK,library=pcall(require,"tc_photos")
    if not indexOK or type(library)~="table" then library={} end
    local illustrated
    local function catalogArt()
        if next(library) then
            local art=D.picture("tc_catalog.png","tc_catalog51")
            if art then return art end
        end
        illustrated=true
        return D.picture("tc_catalog_art.png","tcat_catalog100") or false
    end
    -- Load separately while the game registers the icons, before first selection.
    function Store.prepare()
        if folder==nil then folder=D.picture("tc_folder.png","leonida_local_105") or false
        elseif marks==nil then marks=D.picture("tc_brand.png","tc_brand51") or false
        elseif photos==nil then photos=catalogArt() end
    end
    -- Keep the archive independent of sort order and the save ledger.
    -- Own only the sheets loaded here. The stock UI kit caches its own pictures.
    local resident,failed={},{}
    local function dropSheet(i)
        local item=resident[i]
        local ok,done=pcall(bridge.picture_release,item.key)
        if ok and done then table.remove(resident,i);return true end
        return false
    end
    function Store.clearPhotos()
        for i=#resident,1,-1 do dropSheet(i) end
    end
    local function lookup(id)
        local entry=library[id]
        if not entry then return end
        local sheet,slot=entry[1],entry[2]
        if failed[sheet] then return end
        for i,pic in ipairs(resident) do
            if pic.sheet==sheet then
                table.remove(resident,i)
                table.insert(resident,pic)
                return pic,slot
            end
        end
        if #resident>=3 and not dropSheet(1) then return end
        local name="tc52_"..sheet
        local ok,key=pcall(bridge.picture_load,"tc_photos/"..sheet..".png",name)
        if not ok or type(key)~="string" then
            failed[sheet]=true
            vise.log("TC Phone | missing photo sheet "..sheet)
            return
        end
        local pic={key=key,name=name,sheet=sheet}
        table.insert(resident,pic)
        return pic,slot
    end
    local function price(str)
        return (str:gsub("%$(%d+)",function(d)
            return "$"..d:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
        end))
    end
    local function pageArt(t,pic,slot)
        local w=D.width()
        -- The app that created a page owns its appearance, even after Back.
-- Keep the job module and its accounts independent of the visual theme.
        local real=current==H
        local skin=rows.skin or 3
        local bg,card,fg={3,5,10,1},{10,15,25,1},{236,243,251,1}
        local sub,band={131,158,187,1},{22,31,46,1}
        local hot,pop={4,34,148,1},{85,160,255,1}
        if skin==1 then
            bg,card,hot,pop={1,6,7,1},{5,19,19,1},{0,51,36,1},{45,230,171,1}
        elseif skin==2 then
            bg,card,hot,pop={5,5,8,1},{16,16,21,1},{119,6,8,1},{255,69,52,1}
        elseif skin==4 then
            bg,card,hot,pop={6,3,14,1},{19,11,34,1},{55,9,147,1},{181,100,253,1}
        elseif skin==5 then
            bg,card,hot,pop={9,4,4,1},{26,14,12,1},{99,20,4,1},{255,151,44,1}
        elseif skin==6 then
            bg,card,hot,pop={1,6,9,1},{5,18,24,1},{0,49,43,1},{52,238,145,1}
        end
        local function sprite(x,y,a,b,u,v,p,q,c)
            D.image(folder,x,y,a,b,c or white,{u/1024,v/1216,(u+p)/1024,(v+q)/1216})
        end
        local function surface(x,y,a,b,c)
            if not folder then D.rect(x,y,a,b,c)
            elseif a/b<2 then sprite(x,y,a,b,712,747,96,72,c)
            elseif a/b<3.7 then sprite(x,y,a,b,820,747,126,46,c)
            else sprite(x,y,a,b,712,674,300,60,c) end
        end
        local function text(str,x,y,size,col,width,bold,align)
            str=price(str)
            local measured=D.measure(str,size,bold)
            if measured>width then size=math.max(25,math.floor(size*width/measured)) end
            D.text(str,x,y,{size=size,bold=bold,color=col,max_width=width,align=align})
        end
        local function middle(str,y,size,col)
            text(str,w/2,y,size,col,w-44,true,"center")
        end
        local function mark(x,y,a,b,u,v,p,q,c)
            if marks then D.image(marks,x,y,a,b,c or white,{u/1024,v/1024,(u+p)/1024,(v+q)/1024}) end
        end
        local function photo(index,x,y,a,b)
            if index==5 and real then
                D.rect(x,y,a,b,hot)
                surface(x+26,y+32,132,132,card)
                text("P",x+92,y+32,104,pop,116,true,"center")
                text("BELVILLE",x+188,y+40,42,white,a-212,true)
                text("Single space permit",x+190,y+104,29,white,a-210,false)
                return
            end
            if pic then
                local u,v=slot%2/2,math.floor(slot/2)/4
                D.image(pic,x,y,a,b,white,{u+.001,v+.001,u+.499,v+.249})
                return
            end
            if not photos then D.rect(x,y,a,b,band);return end
            -- Two columns of editorial photography, inset to avoid adjacent pixels.
            local cx,cy=real and 384 or 1152,(index-1)*256+128
            local half=math.min(122,378*b/a)
            local dx=half*a/b
            D.image(photos,x,y,a,b,white,{(cx-dx)/1536,(cy-half)/1024,(cx+dx)/1536,(cy+half)/1024})
        end
        local function logo(x,y,width)
            if current==G and marks then
                mark(x,y,width,width*.25,0,162,610,154)
            elseif real or current==G then
                local side=math.floor(width*.23)
                if folder then sprite(x,y,side,side,real and 712 or 870,8,138,138) end
                text(real and "Palm & Key" or "REDLINE",x+side+12,y+side*.12,side*.65,fg,width-side-10,true)
            else
                local label=({"","","Daybook","RydeMe","Main Street","NestEgg"})[skin]
                if folder then
                    if rows.title~="RydeMe shifts" and D.measure(rows.title,42,true)>245 then
                        surface(20,64,w-40,151,card)
                    else sprite(20,64,w-40,151,712,834+(skin-3)*94,300,80) end
                    local i=skin-1
                    sprite(43,82,44,44,712+i%2*158,8+math.floor(i/2)*158,138,138)
                else surface(20,64,w-40,151,card) end
                text(label,folder and 101 or 46,83,32,white,231,true)
            end
        end
        local sel=active.selected
        if rows.hub then
            -- One opaque backdrop, a single focus ring and six independent app icons.
            -- Never show the bank header, old app, or launcher through the corners.
            local k=w/690
            local function piece(x,y,a,b,u,v,p,q)
                D.image(folder,x*k,y*k,a*k,b*k,white,{u/1024,v/1216,(u+p)/1024,(v+q)/1216})
            end
            if folder then
                piece(0,0,690,1206,0.5,0.5,689,1205)
            else
                D.rect(0,0,w,1080,{36,52,69,1})
                text(Store.hub.title,w/2,116,58,white,w-50,false,"center")
            end
            for i,item in ipairs(rows) do
                local j=i-1
                local x,y=183+j%3*162,414+math.floor(j/3)*178
                if folder then
                    if i==sel then piece(x-69,y-69,138,138,716,496,158,158) end
                    piece(x-59,y-59,118,118,712+j%2*158,8+math.floor(j/2)*158,138,138)
                else
                    local c=i==sel and white or {48,71,97,1}
                    D.rect((x-80)*k,(y-48)*k,160*k,96*k,c)
                    text(item.label,x*k,(y-18)*k,26,i==sel and {15,36,58,1} or white,139,true,"center")
                end
            end
            return
        end
        D.rect(0,0,w,1080,bg)
        text(t,26,13,28,fg,202,true)
        text(Bank.account and ("BuckMe "..cash(balance)) or "Bank offline",w-26,13,25,fg,w-238,true,"right")
        -- Full-width status area shares the exact page color.
        if rows.front then
            logo(22,79,330)
            local own=sel==1
            surface(w-235,82,211,72,own and hot or card)
            text(real and "My places" or "My garage",w-130,99,31,own and white or fg,199,true,"center")
            photo(1,0,180,w,291)
            D.rect(0,378,w,93,{0,1,3,.52})
            if marks then mark(0,317,w,154,1,real and 321 or 577,1022,254)
            else D.rect(0,388,w,83,hot);middle(real and "Find your place" or "Own the road",402,40,white) end
            surface(22,488,w-44,86,sel==2 and hot or card)
            local c=sel==2 and white or fg
            text(real and "Browse homes" or "Shop inventory",44,507,36,c,w-208,true)
            text((real and (#sites-13) or #cars).."  >",w-46,508,33,sel==2 and white or pop,144,true,"right")
            local names=real and {"For sale","Nearby","Budget","Saved","Parking","Motors"} or {"Makes","Classes","Budget","Search","Saved","Realty"}
            local span=(w-36)/3
            for i=3,8 do
                local x=18+((i-3)%3)*span
                local y=i<6 and 588 or 740
                local focus=sel==i
                surface(x+5,y,span-10,142,focus and hot or card)
                local icon=focus and white or pop
                if marks then mark(x+span/2-30,y+19,60,60,(i-1)*96,real and 834 or 930,96,92,icon) end
                text(names[i-2],x+span/2,y+(marks and 89 or 51),31,focus and white or fg,span-16,true,"center")
            end
            middle(sel==1 and rows.summary or rows[sel].detail or rows[sel].label,913,29,sub)
            middle(real and "LEONIDA REALTY" or "REDLINE MOTOR GROUP",984,25,pop)
        else
            local product=rows.product
            local cards=rows[1].art~=nil and not product
            local top=product and 505 or (cards and (pic or photos) and 426 or 234)
            logo(24,72,222)
            if product then
                if rows.change then text("<  "..rows.position.."  >",w-24,79,30,fg,w-278,true,"right") end
                photo(rows.art,0,141,w,200)
                if photos and not pic and rows.art~=5 then
                    D.rect(w-223,294,223,47,{5,14,22,0.85})
                    text(illustrated and "Illustration" or "Category photo",w-15,301,26,white,201,true,"right")
                end
                text(rows[1].label,24,355,38,fg,w-48,true)
                text(rows[1].detail,25,405,29,sub,w-50,false)
                text(product,24,447,35,pop,283,true)
                text(rows.saved and "Saved" or rows.spec,w-24,451,28,sub,w-325,true,"right")
            else
                if rows.order then text("<  "..rows.order.."  >",w-22,81,30,fg,w-276,true,"right") end
                if skin>=3 then text(rows.title=="RydeMe shifts" and "Shifts" or rows.title,43,135,42,white,w-95,true)
                else text(rows.title,24,144,39,fg,w-48,true) end
                if rows.money then
                    local b=rows.money
                    top=364
                    local accent=pop
                    text(b.title,30,230,32,fg,w-60,true)
                    if b.price then
                        local ratio=b.owned and 1 or math.clamp(balance/math.max(1,b.price),0,1)
                        local left=math.max(0,b.price-balance)
                        D.rect(30,282,w-60,9,band)
                        if ratio>0 then D.rect(30,282,(w-60)*ratio,9,accent) end
                        text(b.owned and "Owned" or (left==0 and "Price covered" or cash(left).." to go"),30,302,28,sub,w-160,false)
                        text(math.floor(100*ratio).."%",w-30,302,28,accent,130,true,"right")
                    else
                        text(b.note,30,286,28,sub,w-60,false)
                    end
                elseif cards and (pic or photos) then
                    photo(rows[sel].art or rows[1].art,0,209,w,201)
                    if not pic and rows[sel].art~=5 then
                        D.rect(w-223,363,223,47,{5,14,22,0.85})
                        text(illustrated and "Illustration" or "Category photo",w-15,370,26,white,201,true,"right")
                    end
                end
            end
            local firstRow=product and 2 or 1
            local visible=rows.money and 5 or (product or cards) and 4 or 6
            local stride=product and 117 or (cards and ((pic or photos) and 136 or 178) or 121)
            local first=math.max(firstRow,math.min(sel-math.floor(visible/2),#rows-visible+1))
            for i=first,math.min(first+visible-1,#rows) do
                local r=rows[i]
                local y=top+(i-first)*stride
                local focus=i==sel
                local h=stride-11
                surface(20,y,w-40,h,focus and hot or card)
                local main=focus and white or fg
                local secondary=focus and white or sub
                if r.art then
                    text(r.label,40,y+10,34,main,w-109,true)
                    text(r.detail,40,y+62,28,secondary,w-279,false)
                    text(r.tag,w-39,y+59,31,focus and white or (pop),192,true,"right")
                else
                    text(r.label,40,r.detail and y+11 or y+h/2-22,33,main,w-113,true)
                    if r.detail then text(r.detail,40,y+57,28,secondary,w-97,false) end
                end
                if r.action then
                    local right=r.art and y+16 or y+h/2-15
                    if folder then sprite(w-64,right,22,30,965,749,23,32,focus and white or sub)
                    else text(">",w-42,right-6,32,main,32,true,"right") end
                end
            end
            local total=#rows-firstRow+1
            if total>visible then
                local unit=visible*stride/total
                D.rect(w-11,top+(first-firstRow)*unit,6,visible*unit,pop)
            end
            if cards then text(real and "Leonida Realty" or "Redline Motors",24,979,26,sub,310,false) end
            if total>visible then text((sel-firstRow+1).." / "..total,w-24,977,28,sub,203,true,"right") end
        end
        D.rect(w/2-77,1056,154,7,fg)
    end
    local function handset()
        local p=Helpers.player_ped()
        if not p then return end
        local hash=native("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED","h->u64",p)
        if type(hash)~="string" then return end
        hash=string.lower(hash)
        for _,side in ipairs({"RIGHT","LEFT"}) do
            local h=native("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_"..side.."_HAND","h->h",p)
            if exists(h,hash) then return h,hash end
        end
    end
    local function target(h)
        return native("HUD::_GET_ENTITY_RENDER_TARGET_ID","h,i32->i32",h,0)
    end
    local function bind(h,id)
        return native("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY","h,i32,i32->i32",h,0,id)
    end
    function Store.release()
        -- Keep a failed restore separate from the live screen. Never free a
        -- render target which the old phone could still be displaying.
        if screen then pendingCleanup=screen;screen=nil end
        local s=pendingCleanup
        if not s then Store.waited=0;return true end
        if not N.available() then return false end
        if s.bound and N.handle_valid(s.h) then
            local alive=native("ENTITY::DOES_ENTITY_EXIST","h->b",s.h)
            if alive==nil then return false end
            if alive then
                local model=native("ENTITY::GET_ENTITY_MODEL","h->u64",s.h)
                if type(model)~="string" then return false end
                if model:lower()==s.hash then
                    -- This host can still report the original ID after an override.
                    local id=target(s.h)
                    if not id or id<=0 then return false end
                    if (id==s.original or id==s.id) and bind(s.h,s.original)~=1 then return false end
                end
            end
        end
        N.call("GRAPHICS::_DEALLOCATE_RENDER_TARGET","i32->",s.id)
        pendingCleanup=nil
        Store.waited=0
        vise.log("TC Phone | released "..s.id.." original "..s.original)
        return true
    end
    function Store.inputReady()
        -- Input runs before presentation. Check the current handset on each
        -- leading edge so an unseen button cannot trigger an order.
        local s=screen
        if not s or not s.bound or (s.gap or 0)>0 or (s.empty or 0)>0 or s.list~=rows
            or s.selected~=active.selected or s.saved~=rows.saved then return false end
        local h,hash=handset()
        return h==s.h and hash==s.hash
    end
    local function waitForPhone()
        Store.waited=(Store.waited or 0)+1
        check(Store.waited<18,"Phone display unavailable")
    end
    function Store.present(dt)
        if not active or not phoneVisible then
            if screen or pendingCleanup then Store.release() end
            return
        end
        local h,hash=handset()
        -- Keep the last complete image through short hand changes, with input paused.
        if screen and not h then
            screen.gap=(screen.gap or 0)+1
            if screen.gap<=2 then return end
        end
        if pendingCleanup or (screen and (h~=screen.h or hash~=screen.hash)) then
            if not Store.release() then waitForPhone();return end
        end
        if not h then waitForPhone();return end
        if screen then screen.gap=0 end
        if not screen then
            local old=target(h)
            check(old and old>0,"Phone display is busy")
            local id=native("GRAPHICS::_ALLOCATE_RENDER_TARGET","i32,i32,i32,b->i32",690,1206,28,false)
            check(id and id>0 and id~=old,"Phone display unavailable")
            screen={h=h,hash=hash,id=id,original=old,timer=0,retry=2,age=0}
        end
        local s=screen
        -- The initial bind can precede the graphics upload. Refresh twice after it settles.
        if s.age<14 then
            s.age+=1
            if s.age==5 or s.age==14 then s.retry=1 end
        end
        s.timer-=dt
        if s.timer<=0 then s.clock=time();s.timer=0.5 end
        local transition=s.list~=rows and (rows.hub or (s.list and s.list.hub))
        if s.list==rows and s.selected==active.selected and s.saved==rows.saved and (rows.hub or s.stamp==s.clock) and s.retry<=0 then return end
        local start=nowMs()
        D.begin_frame(dt)
        check(D.backend()=="game","Phone graphics unavailable")
        D.set_screen(690,1206)
        if folder==nil then Store.prepare() end
        if marks==nil then marks=D.picture("tc_brand.png","tc_brand51") or false end
        if photos==nil then photos=catalogArt() end
        -- Resolve before switching targets. Page commands never inherit a previous item's picture.
        local id=rows.photoId or rows[active.selected].photoId
        local pic,slot=lookup(id)
        if pic and s.photoId~=id then s.retry=3 end
        s.photoId=id
        local def=N.call("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID","->i32")
        check(def~=nil and def>=0,"No default display")
        N.call("HUD::SET_TEXT_RENDER_ID","i32->",s.id)
        local ok,why=pcall(pageArt,s.clock,pic,slot)
        N.call("HUD::SET_TEXT_RENDER_ID","i32->",def)
        D.end_frame()
        check(ok,tostring(why))
        if D.count()==0 then
            s.empty=(s.empty or 0)+1
            check(s.empty<6,"Phone draw queue unavailable")
            return
        end
        s.empty=0
        check(D.count()<355,"Phone page too large")
        -- Commit a complete new page to the SAME surface. The launcher may
        -- have rebound its wallpaper during the select/back animation.
        if not s.bound or transition then
            check(bind(h,s.id)==1,"Could not display phone page")
            Store.waited=0
        end
        if not s.bound then
            s.bound=true
            vise.log("TC Phone | handset "..s.original.." -> "..s.id.." sprites "..D.count())
        end
        s.retry-=1
        s.list,s.selected,s.saved,s.stamp=rows,active.selected,rows.saved,s.clock
        if pendingOpen and not pendingOpen.drawn then
            pendingOpen.drawn=true
            pendingOpen.drawMs=start and nowMs()-start or nil
        end
    end
end
vise.ui.on_hud(function() House.draw();if Work and not active and not phoneVisible then Work.drawRide(vise.ui) end end)
local prior=0
local function input()
    local key=vise.input.is_key_down
    local pad=vise.input.pad_is_down
    if key(8) or key(27) or pad("B") then return 1 end
    if key(38) or pad("DPAD_UP") then return 2 end
    if key(40) or pad("DPAD_DOWN") then return 3 end
    if key(13) or pad("A") then return 4 end
    if key(37) or pad("DPAD_LEFT") then return 5 end
    if key(39) or pad("DPAD_RIGHT") then return 6 end
    return 0
end
House.input=input
-- Read the game's mapped controls before suppressing the home screen.
-- VISE's physical pad and keyboard remain available for hosts without game actions.
local actions={0x308588E6,0x911CB09E,0x4403F97F,0x43DBF61F,0xAD7FCC5B,0x65F9EC5B,
               0x156F7119,0x6319DB71,0x05CA7C52,0xC7B5340A,0xA65EBAB4,0xDEB34313}
function Store.controls()
    local value=input()
    for i,action in ipairs(actions) do
        if i<=6 and value==0 then
            -- The previous tick's suppression can mask the mapped value. Sample
            -- each menu action synchronously, then block it before yielding.
            native("PAD::ENABLE_CONTROL_ACTION","i32,u32,b->",0,action,true)
            if native("PAD::IS_CONTROL_PRESSED","i32,u32->b",0,action)==true then value=i end
        end
        native("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,action,false)
    end
    return value
end
local function tick(dt)
    if not N.available() then Threshold.clear();close();review=nil;if lift then lift.cancel=true end;return end
    dt=math.clamp(tonumber(dt) or 1/30,0.001,0.25)
    Work.tick(dt)
    House.uniformTick(dt)
    Threshold.watch(dt)
    if delivery or lift or selector or active or phone.is_open() then Threshold.clear() end
    if next(keys) then updateKeys(dt) end
    if Work.updateMenu(dt,delivery or lift or selector,phone.is_open()) then
        clearInteraction();quiet=.45;return
    end
    if selector then updateFloors(dt);return end
    if delivery then process(dt) end
    if lift and lift.cancel then endLift("Elevator interrupted");quiet=2;return end
    if lift then stepLift(dt);quiet=2;return end
    if not bridge.available() then clearInteraction();close();return end
    if pendingOpen then
        local p=pendingOpen
        p.ticks+=1
        if p.drawn or p.ticks>=30 then
            pendingOpen=nil
            local stats=vise.stats and vise.stats()
            local elapsed=stats and p.at and stats.uptime_ms-p.at or -1
            vise.log(string.format("TC Phone | opened %s | select=%.2fms draw=%.2fms observed=%dms ticks=%d surface=%s lastTick=%dus",
                p.name,p.selectMs or -1,p.drawMs or -1,elapsed,p.ticks,tostring(p.drawn),stats and stats.last_tick_us or -1))
        end
    end
    phoneVisible=phone.is_open()
    local beforePoll=phoneVisible and not active and nowMs() or nil
    local launch=poll(dt)
    if Store.hub.id and not active and not launch then Store.prepare() end
    -- A long Back or Select belongs to the page that consumed its leading edge.
    -- Keep that same press off the home grid until it is released.
    if Store.drain then
        if phoneVisible then
            local held=Store.controls()
            if held==Store.drain then launch=nil else Store.drain=nil end
        else Store.drain=nil end
    end
    if House.tick(dt,launch or active or delivery or phoneVisible) then clearInteraction();return end
    world(dt,launch or active or delivery or phoneVisible)
    if active then
        if not phoneVisible then close();return end
        Bank.age+=dt
        if Bank.age>=2 then
            Bank.age=0
            local id,b=Bank.quote()
            if Bank.account~=id or b~=balance then
                close();say("BuckMe changed. Reopen the app.");return
            end
        end
        local initial=not rows.sampled
        if initial then rows.sampled=true;vise.log("TC Phone | polling "..tostring(rows.title)) end
        local before=initial and vise.stats and vise.stats()
        local pressed=Store.controls()
        if before then vise.log("TC Phone | input elapsed="..tostring(vise.stats().uptime_ms-before.uptime_ms).."ms") end
        local action=prior==0 and pressed~=0 and Store.inputReady() and pressed or 0
        prior=pressed
        if action>0 and pendingOpen==nil and not rows.inputSeen then
            rows.inputSeen=true;vise.log("TC Phone | menu action "..action.." / "..tostring(rows.title))
        end
        if action==1 then back()
        elseif rows.hub and (action==2 or action==3 or action==5 or action==6) then Store.jump(action)
        elseif rows.front and (action==2 or action==3 or action==5 or action==6) then Store.grid(action)
        elseif action==2 then active:move_selection(-1)
        elseif action==3 then active:move_selection(1)
        elseif action==4 then pick()
        elseif rows.change and action>=5 then rows.change(action==5 and -1 or 1)
        elseif rows.cycle and active.selected==2 and action>=5 then rows.cycle(action==5 and -1 or 1) end
        if not active and (pressed==1 or pressed==4) then Store.drain=pressed end
    elseif launch then
        if delivery then say("Delivery in progress");return end
        local start=beforePoll or nowMs()
        local stats=vise.stats and vise.stats()
        -- World scan normally loaded the ledger. All writes still compare against disk.
        refresh()
        current=launch
        prior=4 -- wait for release of the home tile selection
        Store.home()
        pendingOpen={name=current.title,at=stats and stats.uptime_ms,ticks=0,selectMs=start and (nowMs()-start) or nil}
    end
end
vise.on_tick(function(dt)
    local ok,msg=pcall(tick,dt)
    if ok and N.available() then ok,msg=pcall(Store.present,dt or 1/30) end
    if not ok then
        close()
        quiet=4;review=nil;pcall(Work.dismiss);pcall(clearInteraction);pcall(dismissFloors);pcall(House.dismiss)
        if lift then
            if lift.to then pcall(returnToOrigin,lift) end
            endLift()
        end
        finish(tostring(msg))
    end
end)
vise.on_unload(function(reason)
    if reason=="shutdown" then return end
    close()
    Store.clearPhotos()
    if N.available() then pcall(Work.shutdown) end
    if reason~="shutdown" and N.available() then pcall(House.shutdown) end
    if N.available() then for id in pairs(keys) do releaseKey(id) end end
    if reason~="shutdown" then pcall(clearInteraction);pcall(dismissFloors);pcall(House.dismiss) end
    if lift and reason~="shutdown" then endLift() end
    if delivery then native("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",delivery.hash) end
    for _,t in ipairs(tiles) do
        if t.id then pcall(phone.app_remove,t.id) end
    end
end)
vise.log("TC Phone | "..phoneName.." 1.0.0-rc.6 | "..#cars.." cars | "..#sites.." sites")
