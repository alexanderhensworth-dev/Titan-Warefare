-- ENTRY PLUG 01 v6   |   client-only   |   StarterPlayer > StarterPlayerScripts   |   LocalScript
-- Walk up to the plug:   E board     H open or close the hatch     B move the plug in front of you
-- In the seat:           W A S D, left stick or thumbstick drive the two hand grips.  Mouse, drag or right stick look.
--                        On touch you can also grab either grip and pull it.
--                        E exit     R fake city / real world     Jump exit     X emergency exit
-- One script. No menus, no remotes, no assets needed.
local Config = {
    World = "City",          -- what the 360 view starts on:  "City" = built-in test city,  "Real" = your own game world
    RealView = "Viewport",   -- "Viewport" = your world copied live into the 360 screen, the grips can fly you around it
                             -- "Direct"   = the walls simply turn clear: terrain, effects, everything, but no driving
    Terrain = "Rebuild",     -- Viewport mode: "Rebuild" terrain from plates,  "Clone" = try to copy the real one,  "Off"
    Quality = "Auto",        -- "Auto", or 1 (fastest) to 4 (sharpest, most of the map). 3 is the normal phone setting
    Shadows = true,          -- sun shadows in the test city
    Haze = true,             -- far things fade into the air, near things stay crisp
    Grade = true,            -- a little contrast, warmth and glow while you're inside
    Screens = true,          -- dashboard screen and the floating ones
    ShowSeams = true,        -- thin panel lines, so it still feels like the inside of the plug
    ClearSeat = true,        -- seat and body step out of the way when you look right down or behind you
    WakeSpeed = 1,           -- 2 = the screens wake up twice as fast
    Fov = 77,
    LookSpeed = .28, TouchLookSpeed = .3,
    CityEyeHeight = 62, CitySpeed = 26, RealSpeed = 20, TurnSpeed = 38,

    UseMesh = true,          -- falls back to native wedges automatically
    Distance = 16,           -- studs to the broadside of the plug's center line
    StartOpen = false,
    ShowStand = true,
    Solid = true,            -- you can't walk through the plug
    HatchSeconds = 1.5,
    PilotLean = 29,          -- standard block avatar
}
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
assert(player and Run:IsClient(), "Run Entry Plug as a LocalScript in Play mode")
local pg = player:WaitForChild("PlayerGui")
local KEY = "EntryPlug01_Local"
local old = pg:FindFirstChild(KEY)
if old then
    local stop = old:FindFirstChild("Release")
    if stop then stop:Fire() end
    task.wait()
    if old.Parent then old:Destroy() end
end
local UI = Instance.new("ScreenGui")   -- an empty marker for the running copy. Has to be a ScreenGui: Roblox wipes folders in here on every spawn
UI.Name, UI.ResetOnSpawn = KEY, false
UI.Parent = pg
local release = Instance.new("BindableEvent")
release.Name, release.Parent = "Release", UI
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
local function ease(t)
    t = math.clamp(t,0,1)
    return t*t*(3-2*t)
end
local function create(class, parent, props)
    local ob = Instance.new(class)
    for k,v in pairs(props) do ob[k] = v end
    ob.Parent = parent
    return ob
end
local colors = {
    ivory={243,242,236}, shell={228,231,231}, fog={191,198,209}, silver={156,167,183},
    alloy={106,118,138}, grey={69,77,92}, slate={45,49,63}, dark={24,26,34},
    seal={12,14,19}, ink={19,19,22}, scarlet={206,14,33}, crimson={144,12,26},
    gold={222,178,87}, brass={166,112,51}, saffron={255,164,31}, liner={51,35,38},
    pad={48,46,58}, trim={116,112,129}, white={255,251,220}, amber={255,115,25},
    ice={105,224,255}, warning={255,45,18}, black={7,8,12}, blue={36,118,149},
}
local metal = {gold=true,brass=true,silver=true,alloy=true,grey=true}
for k,v in pairs(colors) do colors[k] = rgb(table.unpack(v)) end

-- Model axes: -Z at the instrument nose, +Z at the rear coupling, Y up.
local function construct()
    local model = create("Model",nil,{Name=KEY,WorldPivot=C()})
    local function group(name)
        return create("Model",model,{Name=name,WorldPivot=C()})
    end
    local hull, lid, tub, sled, crown = group("Pressure vessel"),group("Sliding hatch"),
        group("Inner sleeve"),group("Pilot cradle"),group("Interface hood")
    local stand = group("Display cradle")
    -- each hand grip is its own piece, hinged on its pivot axle
    local grips = {[-1]={model=group("Left grip")},[1]={model=group("Right grip")}}
    local seams = group("Panel seams")
    local function solid(g,tag,k,cf,size,kind)
        local p=Instance.new("Part")
        p.Name,p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=tag,true,false,false,false
        p.CastShadow = math.max(size.X,size.Y,size.Z) > .38
        p.TopSurface,p.BottomSurface = Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
        p.Material=metal[k] and Enum.Material.Metal or Enum.Material.SmoothPlastic
        p.Color=colors[k]
        if kind then p.Shape=kind end
        p.Size,p.CFrame=size,cf
        p.Parent=g
        return p
    end
    local function box(g,n,k,cf,x,y,z)
        return solid(g,n,k,cf,V(x,y,z))
    end
    local function oval(g,n,k,cf,x,y,z)
        local p=box(g,n,k,cf,x,y,z)
        create("SpecialMesh",p,{MeshType=Enum.MeshType.Sphere})
        return p
    end
    local function disk(g,n,k,cf,len,r)
        return solid(g,n,k,cf*A(0,pi/2,0),V(len,r*2,r*2),Enum.PartType.Cylinder)
    end
    local function tube(g,n,k,z1,z2,r)
        return disk(g,n,k,C(0,0,(z1+z2)/2),z2-z1,r)
    end
    local function bar(g,n,k,a,b,w,h,up)
        local d=b-a
        return box(g,n,k,CFrame.lookAt((a+b)/2,b,up or V(0,1,0)),w,h or w,d.Magnitude+.012)
    end
    local function path(g,n,k,points,w,h,up)
        for i=2,#points do bar(g,n,k,points[i-1],points[i],w,h,up) end
    end
    -- soft cabin light with no visible lamp
    local function light(g,pos,power,range)
        local p=box(g,"Cabin glow","black",C(pos),.1,.1,.1)
        p.Transparency,p.CastShadow=1,false
        create("PointLight",p,{Brightness=power,Range=range,Color=rgb(255,232,205),Shadows=false})
    end
    local function polar(t,r,z) return A(0,0,-t)*C(0,r,z) end
    -- Shared surface builder. The portable path tessellates the same contours using
    -- right triangular prisms if a client cannot allocate an EditableMesh.
    local assets=game:GetService("AssetService")
    local useMesh=Config.UseMesh
    local emitted=0
    local function wedgeFace(g,tag,k,a,b,c)
        local ab,ac,bc=(a-b).Magnitude,(a-c).Magnitude,(b-c).Magnitude
        if ac>ab and ac>=bc then b,c=c,b elseif bc>ab and bc>ac then a,c=c,a end
        local line=(b-a).Unit
        local foot=a+line*(c-a):Dot(line)
        local altitude=c-foot
        local height=altitude.Magnitude
        if height<.001 then return end
        local up=altitude.Unit
        local function half(p)
            local back=foot-p
            local width=back.Magnitude
            if width<.001 then return end
            back=back.Unit
            local cf=CFrame.fromMatrix((p+c)/2,up:Cross(back),up,back)
            local face=solid(g,tag,k,cf,V(.014,height+.002,width+.002),Enum.PartType.Wedge)
            face.CastShadow=false
            emitted=emitted+1
            if emitted%480==0 then Run.Heartbeat:Wait() end
        end
        half(a) half(b)
    end
    local function surface(g,tag,draw)
        local function fallback()
            draw(false,function(k,a,b,c)
                if (b-a):Cross(c-a).Magnitude>.00001 then wedgeFace(g,tag,k,a,b,c) end
            end)
        end
        if not useMesh then fallback() return end
        local mesh,part
        local ok=pcall(function()
            mesh=assets:CreateEditableMesh()
            assert(mesh)
            local faces={}
            local low,high=V(1000,1000,1000),V(-1000,-1000,-1000)
            local function measure(v)
                low=V(math.min(low.X,v.X),math.min(low.Y,v.Y),math.min(low.Z,v.Z))
                high=V(math.max(high.X,v.X),math.max(high.Y,v.Y),math.max(high.Z,v.Z))
            end
            draw(true,function(k,a,b,c,out,na,nb,nc)
                local u=(b-a):Cross(c-a)
                if u.Magnitude<.000001 then return end
                if u:Dot(out)<0 then b,c=c,b nb,nc=nc,nb u=u*(-1) end
                measure(a) measure(b) measure(c)
                local n=u.Unit
                table.insert(faces,{k,a,b,c,na or n,nb or n,nc or n})
            end)
            local mid=(low+high)/2
            local points,normals,palette={},{},{}
            local function point(v)
                if not points[v] then points[v]=mesh:AddVertex(v-mid) end
                return points[v]
            end
            local function normal(v)
                if not normals[v] then normals[v]=mesh:AddNormal(v) end
                return normals[v]
            end
            for _,f in ipairs(faces) do
                local k=f[1]
                if not palette[k] then palette[k]=mesh:AddColor(colors[k],1) end
                local col=palette[k]
                local id=mesh:AddTriangle(point(f[2]),point(f[3]),point(f[4]))
                mesh:SetFaceColors(id,{col,col,col})
                mesh:SetFaceNormals(id,{normal(f[5]),normal(f[6]),normal(f[7])})
            end
            part=assets:CreateMeshPartAsync(Content.fromObject(mesh),{
                CollisionFidelity=Enum.CollisionFidelity.Box})
            pcall(function() part.RenderFidelity=Enum.RenderFidelity.Precise end)
            part.Name=tag
            part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
            part.Color,part.Material=rgb(255,255,255),Enum.Material.SmoothPlastic
            part.CFrame=C(mid)
            part.Parent=g
        end)
        if not ok then
            if part then part:Destroy() end
            if mesh then mesh:Destroy() end
            useMesh=false
            fallback()
        end
    end

    local R=4.2
    -- The ends terminate at the pressure bulkheads. There is no solid cylinder across the cockpit.
    tube(hull,"Forward porcelain","ivory",-35,-27.2,R)
    tube(hull,"Seal","seal",-27.2,-26.96,4.215)
    tube(hull,"Identification band","scarlet",-26.96,-25.42,4.226)
    tube(hull,"Nose barrel","ivory",-25.42,-5.62,R)
    tube(hull,"Rear barrel","ivory",12.32,20.72,R)
    tube(hull,"Isolation joint","seal",20.72,21,4.222)
    tube(hull,"Contact ring","gold",21,25.88,4.217)
    tube(hull,"Contact lip","brass",25.88,26,4.22)
    tube(hull,"Torque collar","alloy",26,34.16,R)
    tube(hull,"Aft cap","ivory",34.16,37.74,R)
    -- Four spherical sectors end at the edges of the inlets. The axial port is
    -- the common inner boundary. No full sphere or cap spans any of the five mouths.
    local noseOrigin=V(0,0,-35)
    local hubAngle=math.asin(.665/R)
    local slotAngle=rad(34.5)
    surface(hull,"Ceramic intake dome",function(fine,tri)
        local count=fine and 16 or 5
        local rows=fine and 12 or 4
        local function quad(k,a,b,c,d,out)
            tri(k,a,b,c,out) tri(k,a,c,d,out)
        end
        local function skin(a,b,c)
            local x,y,z=(a-noseOrigin).Unit,(b-noseOrigin).Unit,(c-noseOrigin).Unit
            tri("ivory",a,b,c,x+y+z,x,y,z)
        end
        local function join(r1,r2,k,center)
            for j=1,#r1 do
                local nextJ=j%#r1+1
                local a,b,c,d=r1[j],r1[nextJ],r2[nextJ],r2[j]
                if not k then
                    if (a-c).Magnitude<(b-d).Magnitude then
                        skin(a,b,c) skin(a,c,d)
                    else
                        skin(a,b,d) skin(d,b,c)
                    end
                else
                    local midpoint=(a+b+c+d)/4
                    local dir=(midpoint-noseOrigin).Unit
                    local delta=center-midpoint
                    local inward=delta-dir*delta:Dot(dir)
                    quad(k,a,b,c,d,inward.Unit+dir*.32)
                end
            end
        end
        for blade=0,3 do
            local rot=A(0,0,blade*pi/2)
            local function sample(t,p,r)
                return noseOrigin+rot*V(r*sin(t)*sin(p),r*sin(t)*cos(p),-r*cos(t))
            end
            local center=sample(slotAngle,0,R-.64)
            local function ring(blend,scale,depth)
                local loop={}
                for i=0,4*count-1 do
                    local side=math.floor(i/count)
                    local q=2*(i%count)/count-1
                    local x=({-q,-1,q,1})[side+1]
                    local y=({1,-q,-1,q})[side+1]
                    local a=pi/4+i*pi/(2*count)
                    local t=slotAngle+.337*scale*sin(a)
                    local p=math.asin(.54*scale*cos(a)/(R*sin(t)))
                    local edge=hubAngle+(pi/2-hubAngle)*(.5+.5*y)
                    t=t+(edge-t)*blend
                    p=p+(x*pi/4-p)*blend
                    loop[i+1]=sample(t,p,R-depth)
                end
                return loop
            end
            local lip=ring(0,1,0)
            local prev=lip
            for j=1,rows do
                local nextRing=ring(j/rows,1,0)
                join(prev,nextRing)
                prev=nextRing
            end
            prev=lip
            local layers=fine and {{.96,.018,"ivory"},{.89,.071,"shell"},{.825,.19,"fog"},
                {.80,.29,"silver"},{.79,.45,"grey"},{.73,.53,"slate"},{.72,.68,"seal"}}
                or {{.84,.16,"shell"},{.78,.42,"alloy"},{.72,.68,"dark"}}
            for _,layer in ipairs(layers) do
                local inner=ring(0,layer[1],layer[2])
                join(prev,inner,layer[3],center)
                prev=inner
            end
            for j=1,#prev do tri("black",prev[j],prev[j%#prev+1],center,center-noseOrigin) end
        end
        local last
        for _,row in ipairs({{.665,R*cos(hubAngle)},{.574,4.061,"ivory"},{.51,3.96,"fog"},
                {.486,3.72,"alloy"},{.423,3.58,"slate"}}) do
            local loop={}
            for i=1,count*4 do
                local a=pi*i/(2*count)-pi/4
                loop[i]=noseOrigin+V(row[1]*sin(a),row[1]*cos(a),-row[2])
            end
            if last then join(last,loop,row[3],V(0,0,-38.6)) end
            last=loop
        end
    end)
    for i=0,3 do
        local axis=A(0,0,i*pi/2)
        for j=-1,1 do
            local f=C(noseOrigin)*axis*A(slotAngle+j*.128,0,0)
            local r=j==0 and .176 or .107
            disk(hull,"Recessed instrument","grey",f*C(0,0,-3.602),.165,r)
            disk(hull,"Instrument bezel","seal",f*C(0,0,-3.692),.037,r*.78)
            disk(hull,"Optical glass","alloy",f*C(0,0,-3.716),.02,r*.39)
            disk(hull,"Sensor iris","black",f*C(0,0,-3.731),.015,r*.25)
        end
        box(hull,"Index mark","ink",axis*C(0,4.201,-27.55),.45,.044,.42)
    end
    for i,v in ipairs({{.433,"black"},{.322,"grey"},{.279,"seal"},{.156,"silver"},{.11,"black"}}) do
        disk(hull,"Axial sensor",v[2],C(0,0,-38.55-i*.036),.064,v[1])
    end

    for _,s in ipairs({-1,1}) do
        bar(hull,"Alignment V","scarlet",V(.02*s,4.213,-29.18),V(.86*s,4.13,-27.57),.38,.05)
    end
    -- A revolved end cap, a recessed drive socket and swept red inlays.
    surface(hull,"Drive fairing",function(fine,tri)
        if not fine then
            for j=0,11 do
                for i=0,9 do
                    local t=(i+.5)/10
                    local a=j*pi/6+t*.437
                    box(hull,"Blade","scarlet",polar(a,4.216,26.45+t*6.98)*A(0,.257,0),
                        .134+1.29*t^2,.053,.761)
                end
            end
            for i=0,20 do
                local t=i/20
                tube(hull,"Rounded socket","ivory",37.74+i*.06,37.8+i*.06,4.2-.61*t*t)
            end
            return
        end
        local function point(a,r,z) return V(r*sin(a),r*cos(a),z) end
        local function revolve(z1,r1,z2,r2,k,n1,n2)
            for i=0,95 do
                local a,b=i*pi/48,(i+1)*pi/48
                local p,q=point(a,r1,z1),point(b,r1,z1)
                local x,y=point(a,r2,z2),point(b,r2,z2)
                local pa,pb=point(a,cos(n1),sin(n1)),point(b,cos(n1),sin(n1))
                local xa,xb=point(a,cos(n2),sin(n2)),point(b,cos(n2),sin(n2))
                tri(k,p,q,x,pa+xa,pa,pb,xa)
                tri(k,q,y,x,pa+xa,pb,xb,xa)
            end
        end
        for i=0,15 do
            local a,b=i*pi/32,(i+1)*pi/32
            revolve(37.74+1.53*sin(a),3.26+.94*cos(a),37.74+1.53*sin(b),3.26+.94*cos(b),
                "ivory",math.atan2(.94*sin(a),1.53*cos(a)),math.atan2(.94*sin(b),1.53*cos(b)))
        end
        revolve(39.27,3.26,39.24,3.075,"shell",pi/2,1.98)
        revolve(39.24,3.075,39.117,2.943,"silver",1.98,2.96)
        revolve(39.117,2.943,38.12,2.921,"slate",pi,pi)
        for j=0,11 do
            local function blade(t,u)
                local ang=j*pi/6+t*.442+(.015+.153*t^2.47)*u
                local v=point(ang,4.229,26.422+t*7.087)
                return v,point(ang,1,0)
            end
            for i=0,17 do
                for k=-3,2 do
                    local p,n=blade(i/18,k/3)
                    local q,o=blade(i/18,(k+1)/3)
                    local x,h=blade((i+1)/18,k/3)
                    local y,l=blade((i+1)/18,(k+1)/3)
                    tri("scarlet",p,q,x,n,n,o,h)
                    tri("scarlet",q,y,x,n,o,l,h)
                end
            end
        end
    end)
    local offset=useMesh and -1.053 or 0
    for i,v in ipairs({{3.49,"fog"},{3.29,"grey"},{3.13,"seal"},{2.89,"silver"},{2.78,"slate"},
        {2.63,"black"},{1.77,"grey"},{1.65,"seal"},{1.52,"brass"},{1.45,"black"},{.58,"seal"}}) do
        disk(hull,"Coupling",v[2],C(0,0,38.972+i*.038+offset),.08,v[1])
    end
    for j=0,23 do
        local a=j*pi/12
        box(hull,"Socket spline","grey",polar(a,2.23,39.24+offset),.14,.59,.11)
        if j%3==0 then disk(hull,"Recess","dark",polar(a,useMesh and 3.172 or 3.38,useMesh and 39.233 or 39.06),.08,.072) end
    end

    -- Constant-radius staves meet on the outside. The crown lifts clear before translating.
    local step=pi/30
    local function stave(g,n,k,i,r,th,z1,z2,gap)
        return box(g,n,k,polar((i+.5)*step,r*cos(step/2)-th/2,(z1+z2)/2),
            2*r*sin(step/2)-(gap or 0),th,z2-z1)
    end
    for i=-30,29 do
        local j=math.abs(i+.5)
        local edge=math.max(0,j-7.5)*.42
        local a,b=-5.55+edge,12.25-edge
        if j<10 then
            stave(lid,"Hatch skin","ivory",i,R,.202,a,b)
            stave(lid,"Hatch liner","slate",i,4.005,.062,a-.036,b+.036)
            if edge>0 then
                stave(hull,"Chamfer","ivory",i,R,.23,-5.62,a-.065)
                stave(hull,"Chamfer","ivory",i,R,.23,b+.065,12.32)
            end
            stave(hull,"Forward gasket","dark",i,4.18,.25,a-.076,a-.015)
            stave(hull,"Rear gasket","dark",i,4.18,.25,b+.015,b+.076)
        else
            stave(hull,"Shell arc","ivory",i,R,.3,-5.62,12.32)
            stave(tub,"Lining",j<16 and "grey" or "liner",i,3.92,.11,-5.65,12.35)
        end
    end
    for _,s in ipairs({-1,1}) do
        local angle=s*rad(60)
        box(lid,"Hatch edge","ink",polar(angle-s*.008,4.11,3.35),.086,.25,16.15)
        box(lid,"Linear guide","silver",polar(s*rad(51),3.926,3.35),.22,.13,15.93)
        box(hull,"Jamb","fog",polar(angle+s*.024,4.02,3.35),.21,.35,16.1)
        box(tub,"Guide track","seal",C(s*3.33,1.84,3.35),.28,.32,16.05)
        box(tub,"Guide rod","silver",C(s*3.29,1.98,3.35),.14,.105,16.05)
        for _,z in ipairs({-3.67,-.3,3.4,7.1,10.38}) do
            box(tub,"Lock dog","alloy",C(s*3.31,2,z),.29,.14,.32)
            box(tub,"Witness","saffron",C(s*3.3,2.078,z),.14,.03,.09)
        end
    end
    -- Wrapped stencil. Each horizontal slice belongs to the exact hatch or hull stave beneath it.
    local function glyph(s,center,letter)
        for row=0,11 do
            local u=(row+.5)/12
            local ang=rad(42)+u*rad(36)
            local index=math.floor(ang/step)
            local face=(index+.5)*step
            local function mark(x,w,slope)
                local z=4.4-s*(x+center)
                local f=polar(s*face,R*cos(step/2)+.015,z)*C(s*R*math.tan(ang-face),0,0)
                local angle=math.atan(slope or 0)
                box(index<10 and lid or hull,"EVA 01","ink",f*A(0,angle,0),.224/cos(angle),.034,w*cos(angle))
            end
            if letter=="E" then
                if row<2 or row>=10 or row==5 or row==6 then mark(0,1.98) else mark(-.79,.4) end
            elseif letter=="V" or letter=="A" then
                local offset=.12+(letter=="V" and 1-u or u)*.86
                local slope=(letter=="V" and -1 or 1)*.86/(R*rad(36))
                mark(-offset,.435,-slope) mark(offset,.435,slope)
            elseif letter=="0" then
                if row<2 or row>=10 then mark(0,1.94) else mark(-.77,.405) mark(.77,.405) end
            else
                if row<2 then mark(-.165,.78) else mark(.02,.415) end
            end
        end
    end
    for _,s in ipairs({-1,1}) do
        glyph(s,-5.24,"E") glyph(s,-2.94,"V") glyph(s,-.5,"A") glyph(s,3.43,"0") glyph(s,5.49,"1")
        local function badge(y,z,w,h,k)
            box(hull,"Service emblem",k,polar(s*(pi/2-y/R),4.214,-12.5+s*z),h,.047,w)
        end
        for _,q in ipairs({-1,1}) do
            badge(1.22*q,0,2.52,.1,"scarlet")
            badge(1.38,q*.65,.17,.81,"scarlet")
            for i=-4,4 do badge(i*.265,1.21*q,.1,.274,"scarlet") end
        end
        for i=-4,4 do badge(i*.181,0,(4-math.abs(i))*.18+.11,.19,"ink") end
    end
    for _,x in ipairs({-1,1}) do
        box(lid,"Release outline","grey",polar(x*.16,4.211,7.3),.065,.04,6.2)
        box(lid,"Release outline","grey",C(0,4.195,7.3+x*3.1),1.36,.05,.07)
        box(lid,"Latch","silver",C(0,4.21,7.3+x*2.63),.58,.066,.34)
        box(lid,"Latch slot","dark",C(0,4.25,7.3+x*2.63),.37,.03,.09)
    end
    for i=-3,3 do box(lid,"Serial ticks","ink",C(0,4.205,7.3+i*.25),i%2==0 and .5 or .28,.035,.105) end
    -- Bulkheads, conduits, illuminated annular seals.
    for _,s in ipairs({-1,1}) do
        local z=s==-1 and -5.62 or 12.32
        for i,v in ipairs({{3.995,"dark"},{3.72,"alloy"},{3.56,"slate"},{3.29,"seal"},
            {3.07,"grey"},{2.88,"dark"},{2.63,"liner"},{1.98,"seal"},{1.88,"dark"}}) do
            disk(tub,"Bulkhead",v[2],C(0,0,z-s*i*.046),.085,v[1])
        end
        for i=0,31 do
            local a=i*pi/16
            if i%2==0 then disk(tub,"Bolt","silver",polar(a,3.83,z-s*.09),.08,.078) end
        end
        for i=1,4 do
            local x=s*(3.61-.102*i)
            disk(tub,"Longitudinal pipe",i%2==0 and "alloy" or "dark",C(x,-.32*i,3.35),16.7,.115)
        end
        for _,z0 in ipairs({-4.26,-1.4,1.72,5.9,8.54,11.1}) do
            for i=11,20 do
                box(tub,"Liner brace","grey",polar(s*(i+.5)*step,3.742,z0),.398,.086,.115)
            end
        end
        light(tub,V(2.99*s,.78,5.8),1.55,7)
        light(tub,V(3.05*s,.55,-1.88),1.1,6.6)
    end
    light(tub,V(0,3.52,-5.27),1.36,8)
    light(tub,V(0,2.45,11.83),1.65,9)
    light(tub,V(0,2.45,-5.14),1.2,8)
    box(tub,"Lift spine","alloy",C(0,-3.37,3.37),2,.42,15.52)
    for _,z in ipairs({-.3,3.6,7.37}) do
        box(tub,"Lift piston","dark",C(0,-2.78,z),1.55,1.27,1.3)
        box(sled,"Guide","silver",C(0,-2.51,z),1.35,1.37,1.09)
    end
    -- Seat castings. Each station gives Z, center X, half width, upper and
    -- lower surface heights. Paired contours leave open channels for the legs.
    local hip=C(0,-1.22,3.65)*A(rad(Config.PilotLean),0,0)
    local back=hip*A(-pi/2,0,0)
    local identity=C()
    local function shapes(group,name,draw)
        surface(group,name,function(fine,tri)
            local function casting(frame,k,stations,bevel,side,edge)
                local rings={}
                local chamfer=fine or bevel>=.108
                local sides=fine and 8 or (chamfer and 6 or 4)
                local scale=side or 1
                local function make(r)
                    local z,x,w,t,b=r[1],r[2],r[3],r[4],r[5]
                    local d=math.min(bevel,w*.64,(t-b)*.43)
                    local function v(u,h) return frame*V((x+u)*scale,h,z) end
                    local list={v(-w+d,t),v(w-d,t),v(w,t-d),v(w,b+d),v(w-d,b),v(-w+d,b),v(-w,b+d),v(-w,t-d)}
                    if sides==6 then
                        list={list[1],list[2],list[3],v(w,b),v(-w,b),list[8]}
                    elseif sides==4 then
                        list={v(-w,t),v(w,t),v(w,b),v(-w,b)}
                    end
                    return {pts=list,mid=v(0,(b+t)/2)}
                end
                for i,r in ipairs(stations) do rings[i]=make(r) end
                for j=1,#rings-1 do
                    local a,b=rings[j],rings[j+1]
                    for i=1,sides do
                        local nextI=i%sides+1
                        local p,q,r,s=a.pts[i],a.pts[nextI],b.pts[nextI],b.pts[i]
                        local out=(p+q+r+s)/4-(a.mid+b.mid)/2
                        local key=(i==3 or i==sides-1 or i==5 or (sides==4 and i~=1)) and edge or k
                        tri(key,p,q,r,out)
                        tri(key,p,r,s,out)
                    end
                end
                for _,j in ipairs({1,#rings}) do
                    local loop=rings[j].pts
                    local dir=frame.ZVector*(j==1 and -1 or 1)
                    for i=2,sides-1 do tri(k,loop[1],loop[i],loop[i+1],dir) end
                end
            end
            draw(casting,fine)
        end)
    end

    shapes(sled,"Monocoque and foot channels",function(loft,fine)
        local function shell(k,rows,d,edge) loft(identity,k,rows,d,1,edge) end
        -- Swept tip, broad foot pan and narrow tail form a continuous keel.
        shell("silver",{
            {-4.94,0,.14,-1.87,-1.98},{-4.8,0,.65,-1.74,-2.11},{-4.48,0,1.12,-1.62,-2.27},
            {-3.84,0,1.56,-1.49,-2.39},{-2.7,0,1.91,-1.4,-2.46},{-1.69,0,2.16,-1.39,-2.49},
            {-.6,0,2.38,-1.61,-2.49},{1,0,2.42,-1.73,-2.39},{4.4,0,2.31,-1.69,-2.34},
            {6.13,0,2.06,-.89,-1.89},{7.55,0,1.68,-.42,-1.37},{10.77,0,.15,-.48,-.75}
        },.26,"alloy")
        shell("shell",{
            {-4.92,0,.15,-1.784,-1.93},{-4.76,0,.65,-1.647,-1.84},{-4.38,0,1.16,-1.47,-1.79},
            {-3.73,0,1.54,-1.29,-1.67},{-2.55,0,1.91,-1.16,-1.64},{-1.64,0,2.19,-1.08,-1.66},
            {-.85,0,2.29,-1.02,-1.75},{-.65,0,2.27,-1.145,-1.72}
        },.132,"fog")
        shell("slate",{{-1.02,0,1.78,-1.18,-1.69},{-.43,0,1.84,-1.36,-1.83},
            {1.87,0,1.85,-1.61,-1.89},{3.93,0,1.67,-1.54,-1.89},{5.18,0,1.51,-1.23,-1.82}},.105)
        -- A fine dark reveal outlines the long center fairing.
        local center={
            {-3.74,0,.081,-1.26,-1.51},{-3.57,0,.35,-1.213,-1.56},{-3.13,0,.637,-1.116,-1.51},
            {-2.41,0,.76,-1.014,-1.49},{-1.48,0,.784,-.891,-1.54},{-.71,0,.62,-.738,-1.58},
            {-.11,0,.435,-.664,-1.64},{.91,0,.375,-.552,-1.73},{1.48,0,.335,-.47,-1.72},
            {2.46,0,.262,-.34,-1.42}}
        shell("grey",center,.086)
        local inlay={}
        for i,r in ipairs(center) do
            inlay[i]={r[1]+.045,0,r[3]-.046,r[4]+.064,r[4]-.147}
        end
        shell("fog",inlay,.068)
        shell("silver",{{.19,0,.085,-.547,-.651},{.53,0,.272,-.45,-.712},
            {1.11,0,.361,-.35,-.778},{1.83,0,.468,-.161,-.736},
            {2.31,0,.529,-.078,-.529},{2.51,0,.53,-.056,-.352}},.113,"alloy")
        shell("scarlet",{{2.318,0,.542,-.056,-.239},{2.47,0,.567,.003,-.194},
            {2.59,0,.526,.009,-.155}},.046,"crimson")
        shell("slate",{{2.51,0,.487,-.004,-.311},{2.68,0,.412,.006,-.254}},.04)
        -- Contoured rear fairing with two folded shoulders and a central dorsal plate.
        shell("alloy",{{4.8,0,1.6,-.54,-1.81},{5.92,0,1.98,.91,-1.53},
            {6.69,0,2.02,1.31,-1.04},{7.54,0,1.87,1.36,-.838},
            {8.74,0,1.43,1.12,-.81},{10.12,0,.736,.73,-.676},{11.29,0,.12,.29,-.48}},.318,"grey")
        shell("fog",{{5.99,0,1.71,1.13,.47},{6.86,0,1.917,1.62,.54},
            {7.63,0,1.799,1.674,.68},{8.42,0,1.441,1.456,.42},
            {9.96,0,.822,1.09,.17},{11.16,0,.24,.57,-.15},{11.43,0,.067,.32,-.23}},.216,"silver")
        shell("silver",{{7.12,0,.96,1.78,1.41},{7.84,0,1.039,1.801,1.32},
            {8.48,0,.716,1.592,1.21},{10.22,0,.287,1.085,.713},{11.06,0,.069,.656,.317}},.094,"grey")
        for _,s in ipairs({-1,1}) do
            local function mirror(k,rows,d,edge) loft(identity,k,rows,d,s,edge) end
            mirror("dark",{{-.898,.977,.406,-1.108,-1.47},{-.459,.94,.543,-1.222,-1.61},
                {.389,.867,.515,-1.448,-1.76},{2.924,.827,.61,-1.587,-1.86},{3.67,.743,.574,-1.544,-1.78}},.092)
            -- Angular cut-ins on the inside of each armrest expose the foot channels.
            mirror("alloy",{{-2.45,1.575,.22,-1.27,-1.78},{-1.52,1.775,.355,-1.014,-1.91},
                {-.69,1.947,.478,-.911,-1.93},{.44,1.992,.549,-.492,-1.875},
                {1.51,2.042,.624,-.377,-1.826},{3.28,2.053,.602,-.215,-1.759},
                {4.35,1.959,.511,-.093,-1.638},{5.61,1.849,.417,.412,-1.216},
                {6.68,1.651,.381,.975,-.64}},.122,"grey")
            mirror("shell",{{-2.06,1.78,.221,-1.151,-1.489},{-1.49,1.883,.316,-.913,-1.4},
                {-.91,1.97,.406,-.779,-1.286},{-.44,2.078,.34,-.604,-1.102},
                {.31,2.14,.379,-.383,-.949},{.644,2.031,.591,-.286,-.91},
                {1.18,2.038,.68,-.183,-.826},{3.36,2.063,.671,.02,-.655},
                {3.93,2.055,.557,.033,-.619},{4.186,2.064,.4,.049,-.535},
                {4.867,1.963,.37,.147,-.501},{5.605,1.864,.336,.47,-.215},
                {6.351,1.751,.32,.967,.302}},.096,"silver")
            mirror("saffron",{{.29,2.213,.032,-.302,-.459},{.447,2.216,.138,-.228,-.423},
                {1.089,2.236,.188,-.105,-.379},{3.416,2.226,.215,.125,-.222},
                {3.838,2.21,.161,.126,-.119},{3.965,2.21,.051,.086,-.102}},.044,"brass")
            mirror("fog",{{4.34,1.969,.314,.063,-.692},{4.93,1.943,.385,.41,-.57},
                {5.58,1.816,.412,1.046,-.146},{6.26,1.806,.354,1.431,.49},
                {6.874,1.689,.267,1.452,.765},{7.335,1.481,.245,1.474,.779}},.1,"alloy")
            mirror("scarlet",{{5.2,2.051,.108,.709,.476},{5.635,2.002,.149,1.156,.79},
                {6.247,1.985,.146,1.51,1.25},{6.635,1.902,.092,1.496,1.28}},.053,"crimson")
            -- Folded outer stabilizers, kept within the pressure sleeve.
            for j=0,2 do
                local z=.41+j*1.246
                mirror("brass",{{z,2.539,.077,-1.02,-1.27},{z+.33,2.73,.277,-.897,-1.38},
                    {z+.94,2.779,.328,-.778,-1.226},{z+1.02,2.586,.126,-.763,-1.161}},.074)
            end
        end
    end)
    shapes(sled,"Bucket and shoulder supports",function(loft)
        local function pad(k,rows,d,edge) loft(back,k,rows,d,1,edge) end
        pad("grey",{{-.31,0,1.272,-.46,-.946},{.403,0,1.545,-.495,-1.274},
            {1.635,0,1.7,-.526,-1.413},{2.09,0,1.545,-.571,-1.325},{2.891,0,1.23,-.646,-1.268},
            {3.467,0,.824,-.691,-1.073}},.163,"slate")
        pad("pad",{{-.12,0,1.073,-.386,-.76},{.373,0,1.141,-.321,-.73},
            {.786,0,1.014,-.308,-.71},{1.55,0,.931,-.363,-.752},{1.869,0,.802,-.431,-.722}},.083,"dark")
        pad("slate",{{.251,0,.491,-.264,-.452},{.628,0,.703,-.232,-.466},
            {1.277,0,.61,-.305,-.562},{1.626,0,.458,-.339,-.591}},.051,"dark")
        -- Flat six-sided cervical pad and recessed black backing.
        pad("seal",{{1.877,0,.489,-.432,-.742},{2.223,0,.858,-.436,-.918},
            {2.982,0,.844,-.513,-.917},{3.367,0,.546,-.606,-.896}},.112)
        pad("pad",{{1.942,0,.408,-.342,-.615},{2.238,0,.731,-.321,-.668},
            {2.957,0,.713,-.378,-.737},{3.216,0,.477,-.442,-.841}},.083,"grey")
        loft(identity,"pad",{{2.607,0,.764,-1.432,-1.727},{3.104,0,1.158,-1.373,-1.789},
            {3.873,0,1.303,-1.387,-1.88},{4.489,0,1.222,-1.17,-1.789}},.116,1,"dark")
        for _,s in ipairs({-1,1}) do
            loft(back,"slate",{{-.18,1.168,.157,-.033,-.658},{.335,1.25,.272,-.012,-.774},
                {.737,1.281,.19,-.146,-.838},{1.03,1.238,.199,-.238,-.79},
                {1.563,1.206,.324,-.275,-.83},{1.948,1.106,.253,-.22,-.841},
                {2.217,1.052,.126,-.301,-.838}},.067,s,"grey")
            loft(back,"alloy",{{1.89,1.128,.172,-.42,-.901},{2.348,1.05,.302,-.353,-1.12},
                {2.987,.963,.292,-.371,-1.141},{3.415,.649,.195,-.496,-.991}},.109,s,"grey")
        end
    end)

    -- Arched, overhanging interface hood. Separate sliding assembly.
    shapes(crown,"Layered cranial shroud",function(loft,fine)
        local function hood(k,rows,b,edge) loft(identity,k,rows,b,1,edge) end
        hood("grey",{{4.494,0,.823,2.295,1.913},{4.718,0,1.029,2.449,1.871},
            {5.634,0,1.29,2.542,1.641},{6.21,0,1.34,2.411,1.402},{7.09,0,1.119,2.128,1.165}},.164,"slate")
        hood("fog",{{4.65,0,.929,2.438,2.116},{4.939,0,1.108,2.616,2.043},
            {5.64,0,1.258,2.795,1.848},{6.33,0,1.333,2.784,1.636},
            {7.16,0,1.238,2.452,1.535},{7.624,0,1.161,2.117,1.49}},.269,"silver")
        hood("silver",{{4.492,0,.711,2.267,2.027},{4.62,0,.807,2.423,2.128},
            {4.937,0,.863,2.666,2.291},{5.578,0,.929,2.847,2.427},
            {6.286,0,.879,2.841,2.553},{6.811,0,.672,2.667,2.383}},.133,"alloy")
        for _,s in ipairs({-1,1}) do
            loft(identity,"slate",{{4.694,1.032,.114,1.992,1.163},{4.979,1.132,.192,2.224,.911},
                {5.574,1.17,.241,2.191,.807},{6.041,1.205,.197,2.166,1.064}},.088,s,"grey")
            loft(identity,"alloy",{{4.844,1.227,.093,1.759,1.212},{5.1,1.34,.17,2.156,1.006},
                {5.603,1.379,.182,2.254,.943},{6.241,1.358,.126,2.023,1.145}},.084,s,"grey")
        end
    end)
    -- Two raised brows and a fine circumferential break in the head fairing.
    for _,r in ipairs({{4.969,2.688,.79},{5.482,2.836,.873}}) do
        box(crown,"Cowl joint","alloy",C(0,r[2],r[1]),r[3]*2,.022,.035)
        for _,s in ipairs({-1,1}) do
            bar(crown,"Cowl joint","alloy",V(s*r[3],r[2],r[1]),V(s*(r[3]+.102),r[2]-.118,r[1]),.034,.024,V(0,0,1))
        end
    end
    box(crown,"Brow seal","seal",C(0,1.989,4.492),1.497,.157,.065)
    box(sled,"Neck port","dark",back*C(0,-.33,1.724),.718,.147,.192)
    box(sled,"Contact","alloy",back*C(0,-.243,1.724),.452,.036,.071)
    for _,s in ipairs({-1,1}) do
        local function sideDisk(g,n,k,x,y,z,l,r)
            return disk(g,n,k,C(s*x,y,z)*A(0,pi/2,0),l,r)
        end
        local function q(x,y,z) return V(x*s,y,z) end
        sideDisk(sled,"Track pivot","slate",1.486,1.256,6.062,.403,.62)
        sideDisk(sled,"Hinge outer","silver",1.712,1.256,6.062,.134,.483)
        sideDisk(sled,"Hinge ring","alloy",1.79,1.256,6.062,.046,.32)
        sideDisk(sled,"Hinge axis","dark",1.822,1.256,6.062,.06,.145)
        sideDisk(crown,"Headset","slate",1.457,1.527,5.424,.182,.414)
        sideDisk(crown,"Headset cap","silver",1.567,1.527,5.424,.065,.287)
        sideDisk(crown,"Flush bolt","grey",1.61,1.527,5.424,.042,.127)
        bar(sled,"Harness","seal",q(1.179,-.765,4.298),q(.862,-1.186,3.72),.214,.132)
        box(sled,"Release","scarlet",C(q(1.017,-.915,4.036))*A(-.37,-.52*s,0),.268,.145,.188)
        bar(sled,"Rail groove","brass",q(2.226,-.155,.699),q(2.226,.149,3.631),.078,.045)
        if s==1 then bar(sled,"Thumb channel","saffron",q(0,-.366,1.039),q(0,-.033,2.37),.064,.048) end
        -- Two articulated grips with inset pivots, thumb paddles and rubber sleeves.
        sideDisk(sled,"Stick base","grey",2.17,.155,3.006,.384,.197)
        sideDisk(sled,"Pivot axle","silver",2.401,.155,3.006,.114,.145)
        sideDisk(sled,"Axis","seal",2.471,.155,3.006,.046,.068)
        local grip=grips[s].model
        path(grip,"Grip frame","fog",{q(2.25,.112,3.032),q(2.25,.474,2.932),q(2.02,.669,2.958),
            q(1.819,.638,3.037),q(1.647,.443,3.154)},.14,.149)
        bar(grip,"Hand grip","slate",q(1.647,.443,3.154),q(1.639,-.397,3.373),.207,.229)
        box(grip,"Trigger","scarlet",C(q(1.762,.564,3.063))*A(.04,0,.43*s),.135,.09,.158)
        grips[s].pivot=q(2.25,.155,3.006)       -- where it hinges
        grips[s].palm=q(1.643,.06,3.264)        -- where the hand goes
        for j=0,4 do
            box(grip,"Rubber knurl","grey",C(q(1.642,.281-j*.129,3.196+j*.034))*A(-.256,0,0),.224,.041,.241)
        end
        bar(sled,"Latch fork","grey",q(.39,.015,2.514),q(.407,.23,2.369),.147,.128)
        box(sled,"Fork cap","silver",C(q(.407,.242,2.346))*A(.09,0,.19*s),.165,.12,.172)
        for j=0,2 do
            box(sled,"Trim key",({"blue","fog","crimson"})[j+1],C(q(2.519,-.115+j*.021,1.66+j*.219))*A(-.095,0,0),.082,.046,.119)
        end
        box(sled,"Heel block","grey",C(q(.944,-1.418,1.303))*A(-.297,0,0),.963,.635,.231)
        for j=-1,1 do box(sled,"Tread","alloy",C(q(.944,-1.418,1.303))*A(-.297,0,0)*C(0,j*.145,.126),.772,.039,.052) end
        bar(sled,"Aft seam","grey",q(1.069,1.765,7.776),q(.44,1.091,10.032),.046,.042)
        box(crown,"Brow corner","grey",C(q(.794,2.065,4.57))*A(0,.159*s,-.348*s),.183,.181,.16)
    end
    if Config.ShowStand then
        for _,z in ipairs({-18.5,18.5}) do
            box(stand,"Plinth","slate",C(0,-4.903,z),6.8,.374,2.72)
            box(stand,"Gold trim","gold",C(0,-4.68,z),6.47,.112,2.49)
            box(stand,"Saddle","dark",C(0,-4.44,z),5.3,.52,2.27)
            for _,s in ipairs({-1,1}) do
                box(stand,"Saddle cheek","grey",C(2.26*s,-3.91,z)*A(0,0,s*.59),2.14,.76,2.28)
                box(stand,"Support","slate",C(2.526*s,-4.21,z),.938,.857,2.265)
            end
        end
    end
    -- Thin joints between the wall panels, all the way round and across the nose
    if Config.ShowSeams then
        local function hoop(z,r,sides)
            for i=0,sides-1 do
                local p=box(seams,"Seam","slate",polar((i+.5)*2*pi/sides,r,z),2*r*math.tan(pi/sides)+.01,.03,.045)
                p.CastShadow=false
            end
        end
        for _,z in ipairs({-5.5,-1.2,3.1,7.4,11.7}) do hoop(z,3.9,20) end
        hoop(-5.52,1.7,16)
        for i=0,7 do
            local a=(i+.5)*pi/4
            local long=box(seams,"Seam","slate",polar(a,3.9,3.1),.045,.03,17.2)
            local spoke=box(seams,"Seam","slate",polar(a,2.8,-5.52),.045,2.2,.03)
            for _,p in ipairs({long,spoke}) do p.CastShadow=false end
        end
    end
    return {model=model,hull=hull,lid=lid,tub=tub,sled=sled,crown=crown,stand=stand,grips=grips,seams=seams}
end

---------------------------------------------------------------- shared helpers
local links,dead={},false
local function listen(event,callback)
    local link=event:Connect(callback)
    table.insert(links,link)
    return link
end
local function clamp01(x) return math.clamp(x,0,1) end
local function mix(a,b,k) return a+(b-a)*k end
local function ramp(t,a,b) return ease((t-a)/(b-a)) end
local abs,tan=math.abs,math.tan
local INK,WHITE,AMBER,TEAL=rgb(5,9,13),Color3.new(1,1,1),rgb(255,178,66),rgb(120,255,228)

-- if something goes wrong, say so on screen as well: a phone has no output window to look at
local told={}
local function report(where,problem)
    local words=where..": "..tostring(problem)
    if told[words] then return end
    told[words]=true
    warn("[Entry Plug] "..words)
    task.spawn(function()
        for _=1,10 do                        -- Roblox may not be ready for messages in the first seconds
            if pcall(function()
                game:GetService("StarterGui"):SetCore("SendNotification",{Title="Entry plug",Text=words,Duration=20})
            end) then return end
            task.wait(1)
        end
    end)
end

local built,plug=pcall(construct)
if not built then
    report("Could not build the plug",plug)
    return
end
do  -- a newer copy of this script started while this one was still building
    local newest=pg:FindFirstChild(KEY)
    if newest and newest~=UI then plug.model:Destroy() return end
end

local EYE=V(0,1.12,4.22)              -- pilot's eye inside the plug, corrected to the real head once seated
local SEAT=C(0,-1.22,3.65)
local SCREEN_DISTANCE=12              -- just behind the farthest part of the seat
local PANELS={1,2,2,3}                -- how many pictures the 360 screen is made of, per quality level
local STUDIO_HEIGHT=6000              -- the cabin is lifted here (on this screen only) while the 360 view is on

local base,cab,character,root,humanoid   -- base: the plug in your map.  cab: where seat and pilot are right now
local stage="out"                     -- out, opening, boarding, sealing, linked, leaving
local stageTime=0
local progress=Config.StartOpen and 1 or 0
local target=progress
local pilot,previous
local lookYaw,lookPitch=0,-8
local wakeAt,awake=0,false
local world=Config.World=="Real" and "Real" or "City"
local level=3
local immersed=false
local outside={cf=C(),height=30}      -- the viewpoint the 360 screen shows
local drive={L=0,R=0,speed=0,phase=0,steps=0,shake=0,throttle=0,turn=0}

local function box(parent,size,cf,color,shape)
    return create("Part",parent,{
        Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Size=size,CFrame=cf,Color=color,
        Material=Enum.Material.SmoothPlastic,Shape=shape or Enum.PartType.Block,
        TopSurface=Enum.SurfaceType.Smooth,BottomSurface=Enum.SurfaceType.Smooth,
    })
end

---------------------------------------------------------------- test city. It only exists inside the 360 screen, never in your map
local colliders = {}     -- buildings you can't walk through: {x, z, halfX, halfZ}
local seed = 71
local function rnd(a, b)  -- fixed little random, so the city is the same every time
	seed = (seed * 16807) % 2147483647
	return a + (b - a) * (seed / 2147483647)
end

-- "Core" is always drawn, "Detail" is dropped on the lowest quality
local SURFACES = { Grass = Enum.Material.Grass, Asphalt = Enum.Material.Asphalt, Concrete = Enum.Material.Concrete }
local function finish(part, name, material)      -- names tell the haze which parts to leave alone
	part.Name = name
	if material then part.Material = SURFACES[material] end
	return part
end

local function buildCity()
	local world = Instance.new("Folder")
	world.Name = "TestCity"
	local core = create("Folder",world,{Name="Core"})
	local detail = create("Folder",world,{Name="Detail"})

	for x = -1, 1 do
		for z = -1, 1 do
			finish(box(core, Vector3.new(2048, 4, 2048), CFrame.new(x * 2048, -6, z * 2048), Color3.fromRGB(58, 122, 150)), "Water")
		end
	end
	finish(box(core, Vector3.new(860, 6, 900), CFrame.new(0, -3, 60), Color3.fromRGB(150, 164, 140)), "Land", "Grass")
	finish(box(core, Vector3.new(900, 4, 940), CFrame.new(0, -4, 60), Color3.fromRGB(196, 186, 166)), "Land", "Concrete")
	finish(box(core, Vector3.new(58, 0.6, 900), CFrame.new(0, 0.2, 60), Color3.fromRGB(98, 104, 112)), "Land", "Asphalt")
	for z = -300, 420, 120 do
		finish(box(core, Vector3.new(860, 0.5, 30), CFrame.new(0, 0.1, z), Color3.fromRGB(110, 116, 122)), "Land", "Asphalt")
	end
	for z = -370, 490, 60 do
		box(detail, Vector3.new(2.6, 0.3, 22), CFrame.new(0, 0.6, z), Color3.fromRGB(228, 214, 176))
	end

	local walls = {
		Color3.fromRGB(232, 218, 194), Color3.fromRGB(206, 132, 104), Color3.fromRGB(122, 148, 168),
		Color3.fromRGB(240, 234, 222), Color3.fromRGB(172, 186, 164), Color3.fromRGB(220, 176, 122),
	}
	for z = -360, 480, 120 do
		for _, x in ipairs({ -350, -262, -174, -86, 86, 174, 262, 350 }) do
			if rnd(0, 1) > 0.2 then
				local w, d = rnd(44, 64), rnd(50, 78)
				local far = clamp01((abs(x) - 60) / 300)
				local h = rnd(16, 40) + rnd(0, 1) ^ 2 * mix(34, 92, far)
				local px, pz = x + rnd(-6, 6), z + rnd(-5, 5)
				local color = walls[math.floor(rnd(1, 6.99))]
				finish(box(core, Vector3.new(w, h, d), CFrame.new(px, h / 2, pz), color), "Wall", "Concrete")
				box(detail, Vector3.new(w + 0.5, 3, d + 0.5), CFrame.new(px, 1.5, pz), color:Lerp(INK, 0.55))      -- shade where it meets the ground
				if Config.Shadows then
					-- flat shadow, thrown away from the sun and as long as the building is tall
					local away = Vector3.new(-0.5, 0, -0.6).Unit
					local long = h * 1.26 + 8
					local wide = w * math.abs(away.Z) + d * math.abs(away.X)
					local from = Vector3.new(px, 1 + #colliders * 0.004, pz)
					local shade = finish(box(core, Vector3.new(wide * 0.94, 0.06, long), CFrame.lookAt(from + away * long / 2, from + away * long), Color3.fromRGB(18, 26, 48)), "Shade")
					shade.Transparency = 0.52
				end
				box(core, Vector3.new(w + 2, 2.5, d + 2), CFrame.new(px, h + 0.6, pz), color:Lerp(INK, 0.45))
				local floors = math.clamp(math.floor(h / 18), 1, 3)
				for f = 1, floors do
					box(f == floors and core or detail, Vector3.new(w + 0.8, 5, d + 0.8), CFrame.new(px, (f - 0.35) * h / floors, pz), color:Lerp(Color3.fromRGB(46, 70, 92), 0.72))
				end
				table.insert(colliders, { px, pz, w / 2 + 13, d / 2 + 13 })
			end
		end
	end

	-- harbour lamp tower out in the bay
	for i = 0, 5 do
		box(core, Vector3.new(34 - i * 4, 30, 34 - i * 4), CFrame.new(-120, 12 + i * 30, -640) * CFrame.Angles(0, i * 0.26, 0),
			i % 2 == 0 and Color3.fromRGB(238, 232, 220) or Color3.fromRGB(70, 118, 126))
	end
	box(core, Vector3.new(24, 16, 24), CFrame.new(-120, 184, -640), Color3.fromRGB(255, 214, 128))

	-- mountains: big blocks standing on one corner, half sunk, paler with distance
	for i = 1, 22 do
		local a = i / 22 * math.pi * 2 + rnd(-0.07, 0.07)
		local r = rnd(1150, 1800)
		local s = rnd(360, 620)
		local color = Color3.fromRGB(74, 122, 124):Lerp(Color3.fromRGB(176, 206, 220), clamp01((r - 1050) / 850))
		box(core, Vector3.new(s, s * rnd(0.8, 1.2), s), CFrame.new(sin(a) * r, -s * 0.3, -cos(a) * r)
			* CFrame.Angles(0, rnd(0, 6), 0) * CFrame.Angles(rad(45), 0, rad(35)), color)
	end
	-- clouds
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2 + rnd(-0.15, 0.15)
		local r, y = rnd(1900, 2300), rnd(460, 900)
		for j = -1, 1 do
			local s = rnd(260, 380) * (1 - abs(j) * 0.3)
			box(detail, Vector3.new(s, s, s), CFrame.new(sin(a + j * 0.1) * r, y + rnd(-10, 20) - abs(j) * 40, -cos(a + j * 0.1) * r),
				Color3.fromRGB(255, 250, 242):Lerp(Color3.fromRGB(222, 232, 240), rnd(0, 0.5)), Enum.PartType.Ball).Name = "Cloud"
		end
	end
	finish(box(core, Vector3.new(190, 190, 190), CFrame.new(Vector3.new(0.5, 0.62, 0.6).Unit * 2700), Color3.fromRGB(255, 244, 214), Enum.PartType.Ball), "Sun").Material = Enum.Material.Neon
	-- something alive: cars on the streets and two slow airships
	local movers = create("Folder", world, { Name = "Traffic" })
	for i = 1, 8 do
		box(movers, Vector3.new(6, 4.6, 12), CFrame.new(), walls[(i * 5) % 6 + 1]:Lerp(Color3.fromRGB(214, 84, 62), i % 2))
	end
	for _ = 1, 2 do
		box(movers, Vector3.new(26, 22, 86), CFrame.new(), Color3.fromRGB(226, 220, 206))
	end
	return world
end

local function moveTraffic(folder, t)
	for i, car in ipairs(folder:GetChildren()) do
		if i <= 4 then            -- up and down the main avenue
			local way = i % 2 == 0 and 1 or -1
			local z = (t * 34 * way + i * 210) % 840 - 350
			car.CFrame = CFrame.new(14 * way, 2.9, z) * CFrame.Angles(0, way > 0 and math.pi or 0, 0)
		elseif i <= 8 then        -- cross streets
			local way = i % 2 == 0 and 1 or -1
			local x = (t * 28 * way + i * 170) % 800 - 400
			car.CFrame = CFrame.new(x, 2.9, -300 + (i - 5) * 240 + 7 * way) * CFrame.Angles(0, math.pi / 2, 0)
		else
			local a = t * 0.035 + i * 2.6
			car.CFrame = CFrame.new(sin(a) * 620, 250 + i * 12, 60 - cos(a) * 620) * CFrame.Angles(0, -a - math.pi / 2, 0)
		end
	end
end

---------------------------------------------------------------- your own world, mirrored onto the 360 screen
-- A ViewportFrame only draws what is inside it, so nearby parts are copied in and kept in step:
-- big and close things first, up to a limit, a few per frame. Players and moving things stay live.
local CAP     = { 300, 420, 800, 1700 }       -- most map parts shown, per quality level
local REACH   = { 800, 1100, 1400, 2400 }      -- how far to look, in studs
local ADDS    = { 8, 12, 16, 40 }            -- new copies per frame
local CHECKS  = { 250, 400, 500, 1200 }       -- parts looked at per frame
local RIG_CAP = { 5, 8, 12, 30 }            -- players and other characters shown
local TILES   = { 5, 5, 6, 8 }              -- terrain detail
local views = {}                         -- the 360 screen, once it is built
local known, slot = {}, {}               -- every loose part in the map
local shown, shownCount, movers = {}, 0, {}
local rigs = {}                          -- characters: [model] = {parts, last, copies}
local cursor, cut, counts, counting = 1, 40, {}, true
local lookOutside = Vector3.new(0, 0, -1) -- the way the pilot is looking, out there
local haze = Color3.fromRGB(172, 202, 212)

-- air between you and far things: 0 close up, thicker with distance, in steps so colours aren't rewritten all the time
local function airAt(distance)
	if not Config.Haze then return 0 end
	return math.floor(0.7 * (1 - math.exp(-math.max(0, distance - 140) / 950)) * 16 + 0.5) / 16
end

local function rigOf(part)
	local up = part.Parent
	while up and up ~= workspace do
		if up:IsA("Model") and up:FindFirstChildOfClass("Humanoid") then return up end
		up = up.Parent
	end
	return nil
end

local function ours(d)       -- the plug, the pilot and the screen itself never show up in the view
	return d:IsDescendantOf(plug.model) or (character and d:IsDescendantOf(character))
		or d:IsDescendantOf(workspace.CurrentCamera)
end

local function learn(d)
	if d:IsA("BasePart") and not d:IsA("Terrain") and not slot[d] then
		table.insert(known, d)
		slot[d] = #known
	elseif d:IsA("Humanoid") and d.Parent and d.Parent:IsA("Model") and rigs[d.Parent] == nil then
		rigs[d.Parent] = false           -- seen, not copied yet
	end
end
local function forget(part)
	local at, last = slot[part], known[#known]
	if not at then return end
	known[at], slot[last] = last, at
	known[#known], slot[part] = nil, nil
end

local function setCopies(entry, key, value)
	for _, copy in pairs(entry.copies) do copy[key] = value end
end

local function copyPart(part)
	local was = part.Archivable
	part.Archivable = true
	local copy = part:Clone()
	part.Archivable = was
	for _, child in ipairs(copy:GetChildren()) do
		if not (child:IsA("Decal") or child:IsA("SurfaceAppearance") or child:IsA("DataModelMesh")) then child:Destroy() end
	end
	copy.Anchored, copy.CastShadow, copy.LocalTransparencyModifier = true, false, 0
	return copy
end

local function showPart(part)
	local entry = { copies = {}, cf = part.CFrame, color = part.Color, air = 0, plain = not part:IsA("MeshPart") or part.TextureID == "", see = part.Transparency, moving = not part.Anchored }
	for _, p in ipairs(views) do
		local copy = copyPart(part)
		copy.Parent = p.view
		entry.copies[p] = copy
	end
	shown[part] = entry
	shownCount = shownCount + 1
	if entry.moving then table.insert(movers, part) end
end
local function dropPart(part)
	for _, copy in pairs(shown[part].copies) do copy:Destroy() end
	shown[part] = nil
	shownCount = shownCount - 1
end

-- how big a part looks from the plug, as a step from 1 to 64
local function rank(part, eye, ahead)
	local offset, size = part.Position - eye, part.Size.Magnitude
	local distance = math.max(1, offset.Magnitude - size * 0.5)
	if distance > REACH[level] and size < distance * 0.2 then return 0 end
	local look = size / distance
	if level < 4 and offset:Dot(ahead) < -size then look = look * 0.6 end   -- a little less behind you
	return math.clamp(math.floor(math.log(look, 2) * 4) + 32, 1, 64)
end

local function sweep(boost)
	local eye, ahead = outside.cf.Position, lookOutside
	local adds = ADDS[level] * boost
	for _ = 1, math.min(#known, CHECKS[level] * boost) do
		if cursor > #known then
			-- one full pass done: work out how small a part may look and still fit under the limit
			local total = 0
			cut = 1
			for step = 64, 1, -1 do
				total = total + (counts[step] or 0)
				if total > CAP[level] then
					cut = step + 1
					break
				end
			end
			cursor, counts, counting = 1, {}, false
			return
		end
		local part = known[cursor]
		local entry = shown[part]
		if not part:IsDescendantOf(workspace) then
			if entry then dropPart(part) end
			forget(part)
		else
			cursor = cursor + 1
			local step = part.Transparency < 1 and rank(part, eye, ahead) or 0
			if step > 0 then counts[step] = (counts[step] or 0) + 1 end
			if entry then
				if step == 0 or step < cut - 2 or shownCount > CAP[level] * 1.2 and step <= cut then
					dropPart(part)
				else                                 -- keep still things in step too: doors, lifts, colour changes
					local cf, color, see = part.CFrame, part.Color, part.Transparency
					if entry.cf ~= cf then entry.cf = cf; setCopies(entry, "CFrame", cf) end
					local air = entry.plain and airAt((cf.Position - eye).Magnitude - part.Size.Magnitude / 2) or 0
					if entry.color ~= color or entry.air ~= air then
						entry.color, entry.air = color, air
						setCopies(entry, "Color", color:Lerp(haze, air))
					end
					if entry.see ~= see then entry.see = see; setCopies(entry, "Transparency", see) end
					if not entry.moving and not part.Anchored then
						entry.moving = true
						table.insert(movers, part)
					end
				end
			elseif step >= cut and not counting and adds > 0 and shownCount < CAP[level] * 1.1 then
				local rig = rigOf(part)
				if rig then
					if rigs[rig] == nil then rigs[rig] = false end
					forget(part)                     -- characters are copied whole
					cursor = cursor - 1
				elseif ours(part) then
					forget(part)
					cursor = cursor - 1
				else
					adds = adds - 1
					showPart(part)
				end
			end
		end
	end
end

local function dropRig(model)
	local rig = rigs[model]
	if rig then
		for _, link in ipairs(rig.links) do link:Disconnect() end
		for _, copy in pairs(rig.copies) do copy.model:Destroy() end
	end
	rigs[model] = false
end

local function showRig(model)
	local rig = { parts = {}, last = {}, copies = {}, links = {} }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(rig.parts, d)
			d:SetAttribute("HeronId", #rig.parts)
		end
	end
	local was = model.Archivable
	model.Archivable = true                          -- player characters can't be copied without this
	for _, p in ipairs(views) do
		local copy = model:Clone()
		local twins = {}
		for _, d in ipairs(copy:GetDescendants()) do
			if d:IsA("BasePart") then
				local id = d:GetAttribute("HeronId")
				twins[id] = d
				d.Anchored, d.CastShadow, d.LocalTransparencyModifier = true, false, 0
				if ours(rig.parts[id]) then d.Transparency = 1 end
			elseif d:IsA("Humanoid") then
				d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			elseif d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("LayerCollector") then
				d:Destroy()
			end
		end
		copy.Parent = p.view
		rig.copies[p] = { model = copy, twins = twins }
	end
	model.Archivable = was
	for _, part in ipairs(rig.parts) do part:SetAttribute("HeronId", nil) end
	local function changed(d)                        -- new hat, new tool, still loading in
		if d:IsA("BasePart") or d:IsA("Clothing") or d:IsA("CharacterMesh") then rig.dirty = os.clock() end
	end
	table.insert(rig.links, model.DescendantAdded:Connect(changed))
	table.insert(rig.links, model.DescendantRemoving:Connect(changed))
	rigs[model] = rig
end

local function chooseRigs()
	local near = {}
	for model in pairs(rigs) do
		if not model:IsDescendantOf(workspace) then
			dropRig(model)
			rigs[model] = nil
		elseif model ~= character then
			local distance = (model:GetPivot().Position - outside.cf.Position).Magnitude
			if distance < REACH[level] then table.insert(near, { model = model, distance = distance }) end
		end
	end
	table.sort(near, function(a, b) return a.distance < b.distance end)
	local want = {}
	for i = 1, math.min(#near, RIG_CAP[level]) do want[near[i].model] = true end
	for model, rig in pairs(rigs) do
		if rig and (not want[model] or (rig.dirty and os.clock() - rig.dirty > 0.5)) then
			dropRig(model)
		end
		if want[model] and not rigs[model] then showRig(model) end
	end
end

local tick = 0
local function moveCopies()
	tick = tick + 1
	for i = #movers, 1, -1 do
		local part = movers[i]
		local entry = shown[part]
		if not entry or part.Anchored then
			if entry then entry.moving = false end
			movers[i] = movers[#movers]
			movers[#movers] = nil
		else
			local cf = part.CFrame
			if entry.cf ~= cf then entry.cf = cf; setCopies(entry, "CFrame", cf) end
		end
	end
	for model, rig in pairs(rigs) do
		if rig then
			local first = rig.parts[1]
			local far = first and (first.Position - outside.cf.Position).Magnitude > 500
			if not far or tick % 3 == 0 then
				for i, part in ipairs(rig.parts) do
					local cf = part.CFrame
					if rig.last[i] ~= cf then
						rig.last[i] = cf
						for _, copy in pairs(rig.copies) do
							if copy.twins[i] then copy.twins[i].CFrame = cf end
						end
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- terrain: measured with rays and rebuilt as tilted plates
local terrain = workspace:FindFirstChildOfClass("Terrain")
local ground = nil           -- {rings, queue}
local groundRay = RaycastParams.new()
groundRay.FilterType = Enum.RaycastFilterType.Include
groundRay.IgnoreWater = false

local function buildGround()
	if ground or not terrain then return end
	local filled = 1
	pcall(function() filled = terrain:CountCells() end)
	if filled == 0 or Config.Terrain == "Off" then return end
	if Config.Terrain == "Clone" then
		local ok, problem = pcall(function()
			for _, p in ipairs(views) do terrain:Clone().Parent = p.view end
		end)
		if ok then return end
		warn("[Entry Plug] Roblox refused to copy the terrain (" .. tostring(problem) .. "), rebuilding it from parts instead")
	end
	groundRay.FilterDescendantsInstances = { terrain }
	ground = { rings = {}, queue = {} }
	local cell = math.max(10, outside.height * 0.24)
	for r = 1, 3 do
		ground.rings[r] = { cell = cell, n = TILES[level], tiles = {} }
		cell = cell * 3
	end
end

local function measureTile(ring, tile)
	local x, z = (tile.x + 0.5) * ring.cell, (tile.z + 0.5) * ring.cell
	local hit = workspace:Raycast(Vector3.new(x, outside.cf.Position.Y + 1500, z), Vector3.new(0, -4000, 0), groundRay)
	if hit then
		local color
		if hit.Material == Enum.Material.Water then
			color = terrain.WaterColor
		else
			local ok, found = pcall(function() return terrain:GetMaterialColor(hit.Material) end)
			color = ok and found or Color3.fromRGB(106, 127, 63)
		end
		local up = hit.Normal
		local side = up:Cross(abs(up.X) < 0.9 and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)).Unit
		local thick, wide = ring.cell * 0.4, ring.cell * 1.06 / math.max(0.45, up.Y)
		local cf = CFrame.fromMatrix(hit.Position - up * thick / 2, side:Cross(up), up)
		for _, p in ipairs(views) do
			local plate = tile.copies[p]
			if not plate then
				plate = box(p.view, Vector3.new(1, 1, 1), cf, color)
				tile.copies[p] = plate
			end
			plate.Size, plate.CFrame, plate.Color, plate.Transparency = Vector3.new(wide, thick, wide), cf, color, 0
		end
	else
		for _, plate in pairs(tile.copies) do plate.Transparency = 1 end
	end
end

local function sweepGround(boost)
	if not ground then return end
	local at = outside.cf.Position
	if #ground.queue == 0 then
		for r, ring in ipairs(ground.rings) do
			local n = ring.n
			local cx, cz = math.floor(at.X / ring.cell + 0.5), math.floor(at.Z / ring.cell + 0.5)
			local inner = ground.rings[r - 1]
			for ix = cx - n, cx + n - 1 do
				for iz = cz - n, cz + n - 1 do
					local key = (ix % (2 * n)) * 1000 + iz % (2 * n)      -- plates are reused as you move
					local tile = ring.tiles[key]
					if not tile then
						tile = { copies = {} }
						ring.tiles[key] = tile
					end
					local covered = false
					if inner then
						local reach = (inner.n - 1.5) * inner.cell - ring.cell / 2
						covered = abs((ix + 0.5) * ring.cell - at.X) < reach and abs((iz + 0.5) * ring.cell - at.Z) < reach
					end
					if tile.x ~= ix or tile.z ~= iz or tile.covered ~= covered then
						tile.x, tile.z, tile.covered = ix, iz, covered
						table.insert(ground.queue, { ring, tile })
					end
				end
			end
		end
	end
	for _ = 1, math.min(#ground.queue, ({ 12, 18, 24, 60 })[level] * boost) do
		local job = table.remove(ground.queue)
		if job[2].covered then
			for _, plate in pairs(job[2].copies) do plate.Transparency = 1 end
		else
			measureTile(job[1], job[2])
		end
	end
end

---------------------------------------------------------------- light and sky
local CITY_SUN = Vector3.new(-0.5, -0.62, -0.6).Unit     -- low afternoon sun over your shoulder
local function matchLight()
	local top, low, ambient, sun, direction
	if world == "City" then
		-- cool light from the sky, strong warm light from one side: that difference is what gives shapes depth
		top, low, haze = Color3.fromRGB(48, 110, 184), Color3.fromRGB(216, 230, 232), Color3.fromRGB(176, 202, 210)
		ambient, sun, direction = Color3.fromRGB(104, 116, 146), Color3.fromRGB(255, 234, 200), CITY_SUN
	else
		local day = clamp01(sin((Lighting.ClockTime - 6) / 12 * math.pi) * 1.6 + 0.12)
		local edge = clamp01(1 - math.abs(day - 0.45) * 2.4)                 -- warmer near sunrise and sunset
		top = Color3.fromRGB(8, 12, 30):Lerp(Color3.fromRGB(44, 106, 178), day)
		low = Color3.fromRGB(24, 32, 58):Lerp(Color3.fromRGB(212, 228, 232), day):Lerp(Color3.fromRGB(250, 190, 142), edge * 0.6)
		haze = Color3.fromRGB(18, 24, 42):Lerp(Color3.fromRGB(172, 196, 204), day):Lerp(Color3.fromRGB(226, 178, 146), edge * 0.4)
		ambient = Lighting.OutdoorAmbient:Lerp(Color3.fromRGB(36, 42, 66):Lerp(Color3.fromRGB(108, 118, 144), day), 0.55)
		sun = Color3.fromRGB(52, 62, 96):Lerp(Color3.fromRGB(250, 232, 204), day):Lerp(Color3.fromRGB(255, 188, 130), edge * 0.6)
		direction = -Lighting:GetSunDirection() * (day > 0.1 and 1 or -1)
	end
	local colors = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.84, top),
		ColorSequenceKeypoint.new(0.95, top:Lerp(low, 0.62)), ColorSequenceKeypoint.new(1, low),
	})
	for _, p in ipairs(views) do
		p.skyColor.Color, p.floor.BackgroundColor3 = colors, haze
		p.view.Ambient, p.view.LightColor, p.view.LightDirection = ambient, sun, direction
		p.view.BackgroundColor3 = low                 -- soft edges blend into sky instead of a pale outline
	end
end

local function clearMirror()
	for part in pairs(shown) do dropPart(part) end
	for model in pairs(rigs) do dropRig(model) end
	if ground then
		for _, ring in ipairs(ground.rings) do
			for _, tile in pairs(ring.tiles) do
				for _, plate in pairs(tile.copies) do plate:Destroy() end
			end
		end
	end
	movers, ground, cursor, counts, counting = {}, nil, 1, {}, true
end

---------------------------------------------------------------- the 360 screen
-- The screen rides in front of the pilot's eyes, behind the seat, and turns exactly with the head, so
-- whichever way you look (ahead, behind, straight down) you see out.
-- Roblox caps one ViewportFrame at about 1024 pixels a side, which is blurry across a whole phone. So the
-- view is split into upright panels standing around you, each with its own camera and its own full 1000 pixels.
local PIXELS=1000
local screen={panels={}}
local city,cities=nil,{}
local radarSpots                       -- filled in by the status screens

local function layer(parent,name,color,z)
    return create("Frame",parent,{Name=name,Size=UDim2.fromScale(1,1),BackgroundColor3=color,BorderSizePixel=0,ZIndex=z})
end
local surfaces={}                       -- they sit directly in PlayerGui, the only place where ResetOnSpawn=false is kept
local function surface3d(part,name)
    local gui=create("SurfaceGui",pg,{
        Name=name,Face=Enum.NormalId.Front,SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud,
        PixelsPerStud=30,LightInfluence=0,Brightness=1,ClipsDescendants=true,Active=false,Enabled=false,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,Adornee=part,ResetOnSpawn=false,
    })
    surfaces[gui]=true
    return gui
end

-- the wake-up plays on one plain sheet, before the panels take over
local function buildWake()
    screen.sheet=box(nil,V(1,1,.05),C(),INK)
    screen.sheet.Name="Wake sheet"
    screen.gui=surface3d(screen.sheet,"WakeView")
    screen.root=layer(screen.gui,"Root",INK,1)
    screen.root.ClipsDescendants=true
    screen.wash=layer(screen.root,"Dawn",WHITE,2)
    screen.wash.AnchorPoint,screen.wash.Size=Vector2.new(0,.5),UDim2.fromScale(1,4)
    screen.washColor=create("UIGradient",screen.wash,{Rotation=90})
    screen.lines,screen.rings={},{}
    for i=1,14 do
        screen.lines[i]=layer(screen.root,"Line",TEAL,4)
        screen.lines[i].AnchorPoint=Vector2.new(.5,.5)
    end
    for i=1,5 do
        local ring=create("Frame",screen.root,{Name="Ring",AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=1,ZIndex=3})
        create("UICorner",ring,{CornerRadius=UDim.new(1,0)})
        screen.rings[i]={ring,create("UIStroke",ring,{Color=TEAL,Thickness=3})}
    end
end

local function buildPanel()
    local p={part=box(nil,V(1,1,.05),C(),INK)}
    p.part.Name="Surround"
    p.gui=surface3d(p.part,"SurroundView")
    p.root=layer(p.gui,"Root",INK,1)
    p.root.ClipsDescendants=true
    -- sky and far ground meet exactly on the horizon and tilt with it
    p.pivot=create("Frame",p.root,{Name="Horizon",AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=1,ZIndex=1})
    p.sky=layer(p.pivot,"Sky",WHITE,1)
    p.sky.Size=UDim2.fromScale(1,.5)
    p.skyColor=create("UIGradient",p.sky,{Rotation=90})
    p.floor=layer(p.pivot,"Floor",WHITE,1)
    p.floor.Position,p.floor.Size=UDim2.fromScale(0,.5),UDim2.fromScale(1,.5)
    p.mono=layer(p.root,"Sonar",rgb(7,30,36),2)
    p.view=create("ViewportFrame",p.root,{Name="Outside",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=4})
    p.camera=create("Camera",p.view,{FieldOfView=Config.Fov})
    p.view.CurrentCamera=p.camera
    p.lidTop,p.lidLow=layer(p.root,"LidTop",INK,6),layer(p.root,"LidLow",INK,6)
    p.lidLow.AnchorPoint,p.lidLow.Position=Vector2.new(0,1),UDim2.fromScale(0,1)
    p.flash=layer(p.root,"Flash",rgb(214,255,246),9)
    p.flash.BackgroundTransparency=1
    return p
end

local function setPanels(count)
    if #screen.panels==count then return end
    for _,folder in pairs(cities) do folder:Destroy() end
    for _,p in ipairs(screen.panels) do surfaces[p.gui]=nil p.gui:Destroy() p.part:Destroy() end
    cities,screen.panels,screen.aspect={},{},nil
    for i=1,count do screen.panels[i]=buildPanel() end
    views=screen.panels
end

-- Real ViewportFrame masking (see the "ViewportFrame masking" thread on the Roblox forum): put a flat MeshPart whose
-- vertex alpha is 0 in ReplicatedStorage and name it PlugMask. Two copies then cut the picture open like eyelids.
-- Such a mesh has to be made in Blender. Without it, plain dark lids do the same job.
local function findMasks()
    local source=ReplicatedStorage:FindFirstChild("PlugMask")
    if not source or not source:IsA("MeshPart") then return end
    local size=source.Size
    for _,p in ipairs(screen.panels) do
        if not p.mask then
            p.mask={source:Clone(),source:Clone()}
            -- turn the thin side toward the camera, whichever way it was exported
            if size.Y<=size.X and size.Y<=size.Z then p.mask.turn,p.mask.fit=A(pi/2,0,0),function(w,h) return V(w,.01,h) end
            elseif size.X<=size.Y and size.X<=size.Z then p.mask.turn,p.mask.fit=A(0,pi/2,0),function(w,h) return V(.01,h,w) end
            else p.mask.turn,p.mask.fit=C(),function(w,h) return V(w,h,.01) end end
            for _,m in ipairs(p.mask) do m.Anchored,m.Parent=true,p.view end
        end
    end
end

local function setLids(open)           -- 0 shut, 1 open
    for _,p in ipairs(screen.panels) do
        if p.mask then
            local reach=1.2
            local w,h=2*reach*p.tanW*1.05,2*reach*p.tanH*1.05
            for i,m in ipairs(p.mask) do
                m.Size=p.mask.fit(w,h/2)
                m.CFrame=p.camera.CFrame*C(0,(i==1 and 1 or -1)*h*(.25+.55*open),-reach)*p.mask.turn
            end
        end
        local size=UDim2.fromScale(1,.5*math.max(0,1-open))
        p.lidTop.Size,p.lidLow.Size=size,size
        p.lidTop.Visible,p.lidLow.Visible=open<1 and not p.mask,open<1 and not p.mask
    end
end

local function fitScreen(camera)       -- always a little wider than the view, whatever the phone or window shape
    local shape=camera.ViewportSize
    local aspect=math.max(.3,shape.X/math.max(1,shape.Y))
    if screen.aspect==aspect then return end
    screen.aspect=aspect
    local T=tan(rad(Config.Fov)/2)*1.03
    -- some phones draw past the reported size, behind the notch and the rounded corners
    local half=math.min(rad(80),math.atan(T*aspect*1.22))
    screen.T=T
    local count=#screen.panels
    local a=half/count
    for i,p in ipairs(screen.panels) do
        p.yaw=-half+a*(2*i-1)
        p.tanW=tan(a)*1.012                                     -- neighbours overlap a hair, no gap between them
        p.tanH=0
        -- tall enough to cover the view at every spot across this panel
        for step=0,8 do
            local at=p.yaw-a+2*a*step/8
            p.tanH=math.max(p.tanH,T*cos(at)/cos(at-p.yaw))
        end
        local w,h=2*SCREEN_DISTANCE*p.tanW,2*SCREEN_DISTANCE*p.tanH
        p.part.Size=V(w,h,.05)
        local pixels=level==1 and 760 or PIXELS
        p.gui.PixelsPerStud=pixels/math.max(w,h)
        p.w,p.h=w*p.gui.PixelsPerStud,h*p.gui.PixelsPerStud
        p.K=p.w/2/p.tanW                                         -- pixels per unit of angle
        p.camera.FieldOfView=math.deg(2*math.atan(p.tanH))
        p.pivot.Size=UDim2.fromOffset(8*p.K,16*p.K)
        p.turn=A(0,-p.yaw,0)
    end
    local D=SCREEN_DISTANCE
    screen.behind=D/math.cos(a)+.6
    screen.sheet.Size=V(2*D*T*aspect*1.22,2*D*T,.05)
    screen.gui.PixelsPerStud=540/(2*D*T)
    screen.K=540/2/T
end

local function showPanels(on)          -- panels on, or the wake sheet
    if screen.showing==on then return end
    screen.showing=on
    -- once the panels are up the sheet moves behind them as plain sky, so no seam can show
    screen.sheet.Parent=workspace.CurrentCamera
    screen.sheet.Color=on and rgb(158,184,198) or INK
    screen.gui.Enabled=on==false
    for _,p in ipairs(screen.panels) do
        p.part.Parent=on and workspace.CurrentCamera or nil
        p.gui.Enabled=on==true
    end
end

local function aimScreen(camera)
    local head=camera.CFrame
    screen.sheet.CFrame=head*C(0,0,screen.showing and -screen.behind or -SCREEN_DISTANCE-.025)*A(0,pi,0)
    local out=outside.cf*(cab.Rotation:Inverse()*head.Rotation)
    lookOutside=out.LookVector
    for _,p in ipairs(screen.panels) do
        p.part.CFrame=head*p.turn*C(0,0,-SCREEN_DISTANCE-.025)*A(0,pi,0)
        p.camera.CFrame=out*p.turn
        -- where the horizon crosses this panel, and at what tilt
        local up=p.camera.CFrame:VectorToObjectSpace(V(0,1,0))
        local flat=math.sqrt(up.X^2+up.Y^2)
        if flat>.001 then
            local away=math.clamp(up.Z/flat,-3.5,3.5)
            p.pivot.Position=UDim2.new(.5,up.X/flat*away*p.K,.5,-up.Y/flat*away*p.K)
            p.pivot.Rotation=math.deg(math.atan2(up.X,up.Y))
        end
    end
end

---------------------------------------------------------------- which world is on the screen
local cityList={}                       -- things in the city that take on haze: {copies, colour, air}
local hazeAt=1
local function fillCity()
    if not city then city=buildCity() end
    cityList={}
    for index,p in ipairs(screen.panels) do
        if not cities[p] then cities[p]=city:Clone() end
        local copy=cities[p]
        copy.Parent=p.view
        copy.Detail.Parent=level~=1 and level~=2 and copy or nil
        local list=copy:GetDescendants()
        local n=0
        for _,d in ipairs(list) do
            if d:IsA("BasePart") and not (d.Name=="Water" or d.Name=="Land" or d.Name=="Shade" or d.Name=="Cloud" or d.Name=="Sun") and d.Parent.Name~="Traffic" then
                n=n+1
                if index==1 then cityList[n]={copies={},color=d.Color,air=0,at=d.Position,size=d.Size.Magnitude/2} end
                cityList[n].copies[index]=d
                d.Color=cityList[n].color
            end
        end
    end
end
local function hazeCity(count)          -- a few per frame
    if not Config.Haze or #cityList==0 then return end
    for _=1,math.min(count,#cityList) do
        hazeAt=hazeAt%#cityList+1
        local item=cityList[hazeAt]
        local air=airAt((item.at-outside.cf.Position).Magnitude-item.size)
        if item.air~=air then
            item.air=air
            local color=item.color:Lerp(haze,air)
            for _,part in ipairs(item.copies) do part.Color=color end
        end
    end
end

local function showWorld()
    clearMirror()
    for _,folder in pairs(cities) do folder:Destroy() end
    cities,cityList={},{}
    setPanels(PANELS[level])
    if world=="City" then
        outside={cf=CFrame.new(0,Config.CityEyeHeight,330),height=Config.CityEyeHeight}
        matchLight()
        fillCity()
        hazeCity(9999)
    else
        -- start exactly where the pilot's eyes are, so the walls look clear
        local eye=base*C(EYE)
        local _,yaw=base:ToOrientation()
        outside={cf=C(eye.Position)*A(0,yaw,0),height=30}
        matchLight()
        buildGround()
    end
    drive.pos,drive.speed=outside.cf.Position,0
    local _,yaw=outside.cf:ToOrientation()
    drive.yaw=yaw
    drive.lift=nil
    findMasks()
end

local fpsTime,fpsFrames=0,0
local function watchFrameRate(dt)
    if Config.Quality~="Auto" or not awake then return end
    fpsTime,fpsFrames=fpsTime+dt,fpsFrames+1
    if fpsTime<3 then return end
    local fps=fpsFrames/fpsTime
    fpsTime,fpsFrames=0,0
    if level>1 and fps<26 then          -- drop detail first, sharpness only as a last resort
        level=level-1
        local keep,pos,yaw,lift=outside,drive.pos,drive.yaw,drive.lift
        local count=#screen.panels
        showWorld()
        outside,drive.pos,drive.yaw,drive.lift=keep,pos,yaw,lift
        if count~=#screen.panels then
            screen.aspect,screen.showing,screen.open=nil,nil,nil
        end
    end
end

---------------------------------------------------------------- picture finish: contrast, warmth and a soft glow, only while inside
local finishing,hiddenSky
local function setFinish(on)
    if not finishing then
        finishing={
            create("ColorCorrectionEffect",nil,{Name="Plug grade",Contrast=.1,Saturation=.14,Brightness=.01,TintColor=rgb(255,250,243)}),
            create("BloomEffect",nil,{Name="Plug glow",Intensity=.35,Size=20,Threshold=1.5}),
        }
    end
    for _,effect in ipairs(finishing) do effect.Parent=on and Config.Grade and Lighting or nil end
    -- the game's real sun would shine through the 360 screen, so it rests while the screen is up
    if on and not hiddenSky then
        hiddenSky={}
        for _,d in ipairs(Lighting:GetChildren()) do
            if d:IsA("Sky") then
                table.insert(hiddenSky,{d,"CelestialBodiesShown",d.CelestialBodiesShown})
                d.CelestialBodiesShown=false
            elseif d:IsA("SunRaysEffect") then
                table.insert(hiddenSky,{d,"Enabled",d.Enabled})
                d.Enabled=false
            end
        end
        if not Lighting:FindFirstChildOfClass("Sky") then
            table.insert(hiddenSky,{create("Sky",Lighting,{Name="Plug sky",CelestialBodiesShown=false})})
        end
    elseif not on and hiddenSky then
        for _,h in ipairs(hiddenSky) do
            if h[2] then h[1][h[2]]=h[3] else h[1]:Destroy() end
        end
        hiddenSky=nil
    end
end

---------------------------------------------------------------- the plug's moving parts
local lastL,lastR,lastCab
local function placeGrips()
    if lastL==drive.L and lastR==drive.R and lastCab==cab then return end
    lastL,lastR,lastCab=drive.L,drive.R,cab
    for s,g in pairs(plug.grips) do
        -- forward and back like a tank lever, with a slight lean into the turn
        g.now=C(g.pivot)*A(-rad(17)*(s<0 and drive.L or drive.R),0,-rad(7)*drive.turn)*C(-g.pivot)
        g.model:PivotTo(cab*g.now)
    end
end
local function placeCabin()
    plug.sled:PivotTo(cab)
    plug.crown:PivotTo(cab)
    if immersed then plug.seams:PivotTo(cab) end
    if plug.displays then plug.displays:PivotTo(cab) end
    placeGrips()
end
local function mechanics(force)
    if not force and previous==progress then return end
    previous=progress
    plug.lid:PivotTo(base*C(0,1.05*ease(progress/.22),18.35*ease((progress-.22)/.78)))
end

local solidShell
local function place()
    if pilot or not root or not root.Parent then return end
    local f=root.CFrame.LookVector
    f=V(f.X,0,f.Z)
    f=f.Magnitude<.01 and V(0,0,-1) or f.Unit
    local p=root.Position+f*Config.Distance
    local rp=RaycastParams.new()
    rp.FilterType=Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances={character,plug.model}
    rp.RespectCanCollide=true
    local hit=workspace:Raycast(p+V(0,5,0),V(0,-32,0),rp)
    local floorY=hit and hit.Position.Y or root.Position.Y-3
    local center=V(p.X,floorY+(Config.ShowStand and 5.09 or 4.24),p.Z)
    base=CFrame.fromMatrix(center,f,V(0,1,0),f:Cross(V(0,1,0)))
    cab=base
    for _,g in ipairs({plug.hull,plug.tub,plug.stand}) do g:PivotTo(base) end
    mechanics(true)
    placeCabin()
    if solidShell then solidShell.CFrame=base*A(0,pi/2,0) end
    plug.model.Parent=workspace
end

local function useStudio(on)           -- lift seat and pilot away from the map so nothing real can poke into the 360 view
    immersed=on
    local clear=on and world=="Real" and Config.RealView=="Direct"
    for _,g in ipairs({plug.hull,plug.lid,plug.tub,plug.stand}) do g.Parent=not on and plug.model or nil end
    plug.seams.Parent=on and plug.model or nil
    if solidShell then solidShell.Parent=(not on and Config.Solid) and plug.model or nil end
    cab=(on and not clear) and CFrame.new(base.X,base.Y+STUDIO_HEIGHT,base.Z)*base.Rotation or base
    screen.clear=clear
    screen.showing=nil
    if on and not clear then
        setPanels(PANELS[level])
        showPanels(false)
    else
        screen.sheet.Parent,screen.gui.Enabled=nil,false
        for _,p in ipairs(screen.panels) do p.part.Parent,p.gui.Enabled=nil,false end
    end
    setFinish(on and not clear)
    placeCabin()
    if on and not clear then
        showWorld()
    else
        clearMirror()
        for _,folder in pairs(cities) do folder:Destroy() end
        cities,cityList={},{}
    end
end

---------------------------------------------------------------- dashboard and status screens
-- One SurfaceGui on the dashboard pad, three floating in the air. Everything on them is live.
-- Roblox needs a part to hang a SurfaceGui on, so each has a carrier that is completely invisible.
local ui={guis={}}
local function text(parent,x,y,w,h,size,words,color,align)
    return create("TextLabel",parent,{
        BackgroundTransparency=1,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Font=Enum.Font.Michroma,
        TextSize=size,Text=words,TextColor3=color or TEAL,TextXAlignment=align or Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,
        TextStrokeColor3=INK,TextStrokeTransparency=.4,ZIndex=3,
    })
end
local function bar(parent,x,y,w,h,color,clear)
    return create("Frame",parent,{BorderSizePixel=0,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=color or TEAL,BackgroundTransparency=clear or 0})
end
local function statusScreen(name,cf,w,h,pixels,floating)
    local carrier=box(plug.displays,V(w,h,.01),cf,INK)
    carrier.Name,carrier.Transparency=name,1
    local gui=surface3d(carrier,name)
    gui.PixelsPerStud=pixels
    gui.Brightness=1.3
    table.insert(ui.guis,gui)
    local root=layer(gui,"Root",rgb(6,16,22),1)
    if floating then                     -- just light in the air: clear backing, soft corners, thin edge
        root.BackgroundTransparency=.5
        create("UICorner",root,{CornerRadius=UDim.new(0,14)})
        create("UIStroke",root,{Color=TEAL,Thickness=2,Transparency=.45})
    end
    return root,w*pixels,h*pixels
end
local function buildScreens()
    if not Config.Screens then return end
    plug.displays=create("Model",nil,{Name="Status screens",WorldPivot=C()})
    local eye=V(0,1.2,4.2)

    -- the pad in the red frame: which world, hatch, link
    local pad,w=statusScreen("Dash pad",C(0,-.122,2.692)*A(0,pi,0),.77,.215,520)
    ui.place=text(pad,16,8,w-32,46,38,"",AMBER)
    ui.state=text(pad,16,58,w-32,40,29,"")

    -- main readout, floating over the dashboard
    local at=V(0,.47,2.05)
    local main,mw,mh=statusScreen("Main readout",CFrame.lookAt(at,eye),.7,.36,420,true)
    text(main,16,10,120,24,19,"SPEED")
    ui.speed=text(main,14,34,170,66,58,"0",AMBER)
    text(main,mw-126,10,110,24,19,"HEADING",nil,Enum.TextXAlignment.Right)
    ui.heading=text(main,mw-166,34,150,66,50,"000",nil,Enum.TextXAlignment.Right)
    bar(main,16,mh-28,mw-32,10,TEAL,.8)
    ui.link=bar(main,16,mh-28,1,10,TEAL)

    -- floating left: what each hand is doing
    local left,lw=statusScreen("Grip status",CFrame.lookAt(V(-1.32,.84,1.55),eye),1.02,.66,240,true)
    text(left,14,8,lw-28,26,21,"HAND GRIPS")
    ui.levers={}
    for i,name in ipairs({"L","R"}) do
        local x=30+(i-1)*62
        bar(left,x,44,34,92,TEAL,.82)
        bar(left,x-5,89,44,3,TEAL,.3)
        ui.levers[i]=bar(left,x,89,34,1,AMBER)
        text(left,x,136,34,20,17,name,nil,Enum.TextXAlignment.Center)
    end
    ui.checks={}
    for i,name in ipairs({"HATCH","SEAT","VIEW"}) do
        bar(left,150,52+(i-1)*32,11,11,TEAL)
        ui.checks[i]=text(left,168,45+(i-1)*32,80,25,17,name)
    end

    -- floating right: radar, you in the middle, forward is up
    local right,rw,rh=statusScreen("Radar",CFrame.lookAt(V(1.32,.84,1.55),eye),1.02,.66,240,true)
    right.ClipsDescendants=true
    ui.cx,ui.cy=rw/2,rh/2+4
    for i=1,2 do
        local ring=create("Frame",right,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(ui.cx,ui.cy),Size=UDim2.fromOffset(70*i,70*i),BackgroundTransparency=1,ZIndex=2})
        create("UICorner",ring,{CornerRadius=UDim.new(1,0)})
        create("UIStroke",ring,{Color=TEAL,Thickness=1,Transparency=.55})
    end
    ui.blips={}
    for i=1,34 do
        ui.blips[i]=create("Frame",right,{AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(8,8),BorderSizePixel=0,BackgroundColor3=TEAL,BackgroundTransparency=.35,Visible=false,ZIndex=2})
    end
    local you=create("Frame",right,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(ui.cx,ui.cy),Size=UDim2.fromOffset(9,9),Rotation=45,BorderSizePixel=0,BackgroundColor3=AMBER,ZIndex=3})
    you.Name="You"
    text(right,12,6,100,24,19,"RADAR").ZIndex=3

end

local function set(object,key,value)
    if object[key]~=value then object[key]=value end
end
local uiTime,radarTime=0,0
local function drawScreens(dt,t)
    if not plug.displays then return end
    uiTime=uiTime+dt
    if uiTime<.07 then return end
    uiTime=0
    local lit=t>2.4
    for _,gui in ipairs(ui.guis) do set(gui,"Enabled",lit) end
    if not lit then return end
    local link=clamp01((t-2.6)/6.2)
    set(ui.place,"Text",t<9 and "WAKING UP" or (screen.clear and "OPEN WALLS" or world=="City" and "TEST CITY" or "LIVE WORLD"))
    set(ui.state,"Text",t<9 and string.format("LINK %d%%",link*100) or "HATCH SEALED")
    set(ui.speed,"Text",string.format("%d",abs(drive.speed)*1.4+.5))
    local yaw=math.deg(drive.yaw or 0)+lookYaw*0
    set(ui.heading,"Text",string.format("%03d",math.floor(-yaw%360)))
    ui.link.Size=UDim2.fromOffset(262*link,10)
    set(ui.link,"BackgroundColor3",link<1 and AMBER or TEAL)
    for i,value in ipairs({drive.L,drive.R}) do
        local tall=45*abs(value)
        ui.levers[i].Position=UDim2.fromOffset(30+(i-1)*62,value>0 and 90-tall or 90)
        ui.levers[i].Size=UDim2.fromOffset(34,math.max(1,tall))
    end
    radarTime=radarTime+1
    if radarTime%3~=0 or t<9 then return end
    -- radar
    local n=0
    local flat=A(0,drive.yaw or 0,0)
    local function blip(position,w,d,color,angle)
        if n>=#ui.blips then return end
        local rel=flat:VectorToObjectSpace(position-outside.cf.Position)
        local reach=world=="City" and 330 or 220
        local x,y=rel.X/reach*70,rel.Z/reach*70
        if abs(x)>112 or abs(y)>68 or (x<-24 and y<-50) then return end     -- off the glass, or under the label
        n=n+1
        local b=ui.blips[n]
        b.Visible=true
        b.Position=UDim2.fromOffset(ui.cx+x,ui.cy+y)
        b.Size=UDim2.fromOffset(math.max(4,w/reach*70),math.max(4,d/reach*70))
        b.Rotation=angle
        b.BackgroundColor3=color
    end
    local turned=math.deg(drive.yaw or 0)
    if world=="City" then
        for _,c in ipairs(colliders) do blip(V(c[1],0,c[2]),(c[3]-13)*2,(c[4]-13)*2,TEAL,turned) end
    else
        for _,other in ipairs(Players:GetPlayers()) do
            local r=other~=player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
            if r then blip(r.Position,9,9,rgb(255,104,86),45) end
        end
        for part in pairs(shown) do
            if part.Size.Y>6 and math.max(part.Size.X,part.Size.Z)>8 and math.max(part.Size.X,part.Size.Z)<140 then blip(part.Position,part.Size.X,part.Size.Z,TEAL,turned) end
        end
    end
    for i=n+1,#ui.blips do set(ui.blips[i],"Visible",false) end
end

---------------------------------------------------------------- the pilot
-- The seat pose is laid over the avatar's joints every frame and never written into them, so nothing is left
-- bent if something interrupts it. Works with R6, R15 and the newer AnimationConstraint avatars, at any size.
local JOINT={
    LowerTorso="Root",Torso="Root",UpperTorso="Waist",Head="Neck",
    LeftUpperArm="LeftShoulder",LeftLowerArm="LeftElbow",LeftHand="LeftWrist",["Left Arm"]="LeftShoulder",
    RightUpperArm="RightShoulder",RightLowerArm="RightElbow",RightHand="RightWrist",["Right Arm"]="RightShoulder",
    LeftUpperLeg="LeftHip",LeftLowerLeg="LeftKnee",LeftFoot="LeftAnkle",["Left Leg"]="LeftHip",
    RightUpperLeg="RightHip",RightLowerLeg="RightKnee",RightFoot="RightAnkle",["Right Leg"]="RightHip",
}
local function seatAngle(name)
    local side=name:find("Left") and -1 or 1
    local function pitch(angle) return A(rad(angle),0,0) end
    if name:find("Hip") then return C(.064*side,0,0)*A(0,-side*.294,0)*pitch(95-Config.PilotLean) end
    if name:find("Shoulder") then return pitch(70-Config.PilotLean) end
    if name:find("Elbow") then return pitch(20) end
    if name:find("Knee") then return pitch(-12) end
    if name:find("Ankle") then return pitch(-18) end
    if name=="Neck" then return pitch(-Config.PilotLean-8) end
    return C()
end
local function findJoints()
    local list,byName,done={},{},{[root]=true}
    for _,d in ipairs(character:GetDescendants()) do
        local j
        if d:IsA("Motor6D") and d.Part0 and d.Part1 then
            j={joint=d,a=d.Part0,b=d.Part1,c0=d.C0,c1=d.C1}
        elseif d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
            j={joint=d,a=d.Attachment0.Parent,b=d.Attachment1.Parent,c0=d.Attachment0.CFrame,c1=d.Attachment1.CFrame}
        end
        j=j and JOINT[j.b.Name] and j.b.Parent==character and j
        if j then
            j.name=JOINT[j.b.Name]
            j.seated=j.c0:Inverse()*(C(j.c0.Position)*seatAngle(j.name)*j.c0.Rotation)
            byName[j.name]=j
        end
    end
    -- parents before children, starting at the root part
    local found=true
    while found do
        found=false
        for name,j in pairs(byName) do
            if done[j.a] and not done[j.b] then
                done[j.b]=true
                table.insert(list,j)
                found=true
            end
        end
    end
    return list,byName
end

-- turn that points a bone the way it should go. X stays the elbow's hinge.
local function aim(along,hinge,bone)
    local localX=V(1,0,0)-bone*bone.X
    return CFrame.fromMatrix(V(0,0,0),hinge,-along,hinge:Cross(-along))
        *CFrame.fromMatrix(V(0,0,0),localX.Unit,-bone,localX.Unit:Cross(-bone)):Inverse()
end
-- where the arm has to be for the hand to hold its grip
local function reach(side,frames)
    local names=pilot.byName
    local word=side<0 and "Left" or "Right"
    local shoulder,elbow,wrist=names[word.."Shoulder"],names[word.."Elbow"],names[word.."Wrist"]
    if not shoulder or not frames[shoulder.a] then return end
    local g=plug.grips[side]
    local palm=(cab*g.now*C(g.palm)).Position
    local from=(frames[shoulder.a]*shoulder.c0).Position
    if not elbow or not wrist then                              -- R6: one straight arm, pointed at the grip
        local bone=(V(0,-shoulder.b.Size.Y/2,0)-shoulder.c1.Position).Unit
        local along=(palm-from).Unit
        local hinge=cab.RightVector-along*cab.RightVector:Dot(along)
        return C(from)*aim(along,hinge.Unit,bone)*C(-shoulder.c1.Position)
    end
    local up,low=elbow.c0.Position-shoulder.c1.Position,wrist.c0.Position-elbow.c1.Position
    local a,b=up.Magnitude,low.Magnitude
    local goal=palm+cab:VectorToWorldSpace(V(.03*side,.1,.16))
    local d=goal-from
    local size=math.clamp(d.Magnitude,abs(a-b)+.05,(a+b)*.995)
    local line=d.Unit
    local out=cab:VectorToWorldSpace(V(.75*side,-1,.35))
    out=(out-line*out:Dot(line)).Unit
    local c=math.clamp((a*a+size*size-b*b)/(2*a*size),-1,1)
    local bend=from+line*a*c+out*a*math.sqrt(1-c*c)
    local first,second=(bend-from).Unit,(from+line*size-bend).Unit
    local hinge=first:Cross(second).Unit
    return C(from)*aim(first,hinge,up.Unit)*C(-shoulder.c1.Position),
        C(bend)*aim(second,hinge,low.Unit)*C(-elbow.c1.Position)
end

local function poseStep()
    if not pilot or not pilot.hrp.Parent then return end
    local a=ease(pilot.phase)
    local seat=cab*SEAT*A(rad(Config.PilotLean),0,0)*C(0,pilot.hip,0)
    if a<1 then
        pilot.hrp.CFrame=pilot.original:Lerp(seat,a)+V(0,3*sin(pi*a),0)      -- over the edge and in
    else
        pilot.hrp.CFrame=seat
    end
    local frames={[pilot.hrp]=pilot.hrp.CFrame}
    local wanted={}
    for _,j in ipairs(pilot.joints) do
        local parent=frames[j.a]
        local turn=C():Lerp(j.seated,a)
        local side=j.name:find("Left") and -1 or 1
        if j.name:find("Shoulder") then
            wanted[side]={reach(side,frames)}
            if wanted[side][1] then
                turn=turn:Lerp(j.c0:Inverse()*parent:Inverse()*wanted[side][1]*j.c1,ramp(a,.55,1))
            end
        elseif j.name:find("Elbow") and wanted[side] and wanted[side][2] then
            turn=turn:Lerp(j.c0:Inverse()*parent:Inverse()*wanted[side][2]*j.c1,ramp(a,.55,1))
        end
        if j.joint.Parent then j.joint.Transform=turn end
        frames[j.b]=parent*j.c0*turn*j.c1:Inverse()
    end
    pilot.frames=frames
end

local function measureEye()            -- your real eye height, whatever avatar you use
    local neck=pilot.byName.Neck
    local head=neck and pilot.frames and pilot.frames[neck.b]
    if not head then return end
    local at=cab:PointToObjectSpace(head.Position)+V(0,.12,-.2)
    EYE=V(0,math.clamp(at.Y,.95,1.75),math.clamp(at.Z,3.7,4.4))
    -- anything else of yours that reaches the camera (big shoulders, bulky clothing) goes too
    local eye=cab*C(EYE)
    for _,b in ipairs(pilot.body) do
        local cf=pilot.frames[b.box]
        if cf and not b.head then
            local p,half=cf:PointToObjectSpace(eye.Position),b.box.Size/2
            local x,y,z=math.max(0,abs(p.X)-half.X),math.max(0,abs(p.Y)-half.Y),math.max(0,abs(p.Z)-half.Z)
            if x*x+y*y+z*z<.55^2 then b.head=true end
        end
    end
end

local savedCam
local function restoreCam()
    local old=savedCam
    savedCam=nil
    Input.MouseBehavior=Enum.MouseBehavior.Default
    Input.MouseIconEnabled=true
    if not old or not old.camera.Parent then return end
    old.camera.FieldOfView=old.fov
    if humanoid and humanoid.Parent then old.camera.CameraSubject=humanoid end
    old.camera.CameraType=old.kind==Enum.CameraType.Scriptable and Enum.CameraType.Custom or old.kind
end

local function beginPilot()
    if not root or not root.Parent or not humanoid or humanoid.Health<=0 or humanoid.SeatPart or root.Anchored then return false end
    humanoid:UnequipTools()
    local state={hrp=root,hum=humanoid,original=root.CFrame,rotate=humanoid.AutoRotate,stand=humanoid.PlatformStand,phase=0,body={}}
    pilot=state
    state.joints,state.byName=findJoints()
    local hips=state.byName.LeftHip
    -- distance from the root part down to the hips, so small and tall avatars both land on the cushion
    local drop=1
    if hips then
        local at=C()
        for _,j in ipairs(state.joints) do
            if j.b==hips.a then at=at*j.c0*j.c1:Inverse() end
        end
        drop=-(at*hips.c0).Position.Y
    end
    state.hip=math.clamp(drop,.4,2.5)
    humanoid.AutoRotate=false
    humanoid.PlatformStand=true
    root.AssemblyLinearVelocity,root.AssemblyAngularVelocity=V(0,0,0),V(0,0,0)
    root.Anchored=true
    for _,p in ipairs(character:GetDescendants()) do
        if p:IsA("BasePart") or p:IsA("Decal") then
            local owner=p:IsA("Decal") and p.Parent or p
            -- the camera sits where your head and chest are, so those are never drawn. Arms and legs are.
            local head=owner.Name=="Head" or owner.Name=="Torso" or owner.Name=="UpperTorso" or owner:FindFirstAncestorOfClass("Accessory")~=nil
            table.insert(state.body,{part=p,box=owner,before=p.LocalTransparencyModifier,head=head})
        end
    end
    local camera=workspace.CurrentCamera
    savedCam={camera=camera,kind=camera.CameraType,fov=camera.FieldOfView,cf=camera.CFrame}
    lookYaw,lookPitch=0,-8
    return true
end

local function releasePilot()
    local state=pilot
    pilot=nil
    if not state then return end
    for _,j in ipairs(state.joints) do
        if j.joint.Parent then j.joint.Transform=C() end
    end
    for _,b in ipairs(state.body) do
        if b.part.Parent then b.part.LocalTransparencyModifier=b.before end
    end
    if state.hrp.Parent then
        state.hrp.CFrame=state.original
        state.hrp.AssemblyLinearVelocity,state.hrp.AssemblyAngularVelocity=V(0,0,0),V(0,0,0)
        state.hrp.Anchored=false
    end
    if state.hum.Parent then
        state.hum.PlatformStand=state.stand
        state.hum.AutoRotate=state.rotate
    end
    task.delay(.6,function()           -- once the camera has settled, make sure nothing stayed invisible
        local c=player.Character
        local head=c and c:FindFirstChild("Head")
        if pilot or not head or (workspace.CurrentCamera.CFrame.Position-head.Position).Magnitude<2 then return end
        for _,d in ipairs(c:GetDescendants()) do
            if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier=0 end
        end
    end)
end

---------------------------------------------------------------- hands on: keys, thumbstick, gamepad, or pull the grips yourself
local touchMode=Input.TouchEnabled and not Input.KeyboardEnabled
local controls                          -- Roblox's own thumbstick, read only
task.spawn(function()
    pcall(function()
        controls=require(player:WaitForChild("PlayerScripts",10):WaitForChild("PlayerModule",10)):GetControls()
    end)
end)
local pulls,looking={},nil               -- fingers holding a grip, finger looking around

listen(Input.LastInputTypeChanged,function(kind)
    if kind==Enum.UserInputType.Touch then touchMode=true
    elseif kind==Enum.UserInputType.Keyboard or kind==Enum.UserInputType.Gamepad1 or kind==Enum.UserInputType.MouseMovement then touchMode=false end
end)
listen(Input.InputBegan,function(input,processed)
    if stage~="linked" or input.UserInputType~=Enum.UserInputType.Touch then return end
    for side,g in pairs(plug.grips) do
        local at,seen=workspace.CurrentCamera:WorldToScreenPoint((cab*g.now*C(g.palm)).Position)
        if seen and (V(at.X,at.Y,0)-V(input.Position.X,input.Position.Y,0)).Magnitude<64 and not pulls[side] then
            pulls[side]={input=input,from=input.Position.Y,value=0}
            return
        end
    end
    if not processed and not looking then looking={input=input,last=input.Position} end
end)
listen(Input.InputChanged,function(input)
    for _,p in pairs(pulls) do
        if p.input==input then p.value=math.clamp((p.from-input.Position.Y)/80,-1,1) return end
    end
    if looking and looking.input==input then
        lookYaw=lookYaw+(input.Position.X-looking.last.X)*Config.TouchLookSpeed
        lookPitch=lookPitch+(input.Position.Y-looking.last.Y)*Config.TouchLookSpeed
        looking.last=input.Position
    end
end)
listen(Input.InputEnded,function(input)
    for side,p in pairs(pulls) do
        if p.input==input then pulls[side]=nil end
    end
    if looking and looking.input==input then looking=nil end
end)

local function readInput()               -- turn, throttle
    local function key(a,b) return (Input:IsKeyDown(a) or Input:IsKeyDown(b)) and 1 or 0 end
    local turn=key(Enum.KeyCode.D,Enum.KeyCode.Right)-key(Enum.KeyCode.A,Enum.KeyCode.Left)
    local throttle=key(Enum.KeyCode.W,Enum.KeyCode.Up)-key(Enum.KeyCode.S,Enum.KeyCode.Down)
    if Input.GamepadEnabled then
        for _,input in ipairs(Input:GetGamepadState(Enum.UserInputType.Gamepad1)) do
            if input.KeyCode==Enum.KeyCode.Thumbstick1 and input.Position.Magnitude>.15 then
                turn,throttle=turn+input.Position.X,throttle+input.Position.Y
            end
        end
    end
    if touchMode then
        local move
        if controls then
            local ok,v=pcall(function() return controls:GetMoveVector() end)
            move=ok and v or nil
        end
        if not move and humanoid then move=workspace.CurrentCamera.CFrame:VectorToObjectSpace(humanoid.MoveDirection) end
        if move then turn,throttle=turn+move.X,throttle-move.Z end
    end
    return math.clamp(turn,-1,1),math.clamp(throttle,-1,1)
end

local rays=RaycastParams.new()
rays.FilterType=Enum.RaycastFilterType.Exclude
local function blocked(x,z)
    if abs(x)>400 or z<-360 or z>480 then return true end
    for _,b in ipairs(colliders) do
        if abs(x-b[1])<b[3] and abs(z-b[2])<b[4] then return true end
    end
    return false
end
local function driveStep(dt)
    local turn,throttle=0,0
    if stage=="linked" then turn,throttle=readInput() end
    -- two levers: both forward to go, one against the other to turn. A hand on a grip beats the keys.
    local wantL=pulls[-1] and pulls[-1].value or math.clamp(throttle+turn,-1,1)
    local wantR=pulls[1] and pulls[1].value or math.clamp(throttle-turn,-1,1)
    local k=1-math.exp(-11*dt)
    drive.L,drive.R=mix(drive.L,wantL,k),mix(drive.R,wantR,k)
    if abs(drive.L)<.004 and wantL==0 then drive.L=0 end
    if abs(drive.R)<.004 and wantR==0 then drive.R=0 end
    drive.throttle,drive.turn=(drive.L+drive.R)/2,(drive.L-drive.R)/2
    placeGrips()
    if not awake or screen.clear or not drive.pos then return end

    local top=world=="City" and Config.CitySpeed or Config.RealSpeed
    drive.speed=mix(drive.speed,drive.throttle*top,1-math.exp(-2.8*dt))
    if abs(drive.speed)<.05 and drive.throttle==0 then drive.speed=0 end
    drive.yaw=drive.yaw-rad(Config.TurnSpeed)*drive.turn*dt
    local bob,roll=0,0
    if drive.speed~=0 then
        local move=A(0,drive.yaw,0).LookVector*drive.speed*dt
        if world=="City" then
            if not blocked(drive.pos.X+move.X,drive.pos.Z) then drive.pos=drive.pos+V(move.X,0,0) end
            if not blocked(drive.pos.X,drive.pos.Z+move.Z) then drive.pos=drive.pos+V(0,0,move.Z) end
        else
            rays.FilterDescendantsInstances={plug.model,character}
            local function ground(at)
                local hit=workspace:Raycast(at+V(0,2,0),V(0,-600,0),rays)
                return hit and hit.Position.Y
            end
            if not drive.lift then drive.lift=drive.pos.Y-(ground(drive.pos) or drive.pos.Y-6) end
            if not workspace:Raycast(drive.pos,move.Unit*6,rays) then
                drive.pos=drive.pos+move
                local floor=ground(drive.pos)
                if floor then drive.pos=drive.pos+V(0,(floor+drive.lift-drive.pos.Y)*(1-math.exp(-6*dt)),0) end
            end
        end
    end
    if world=="City" then                -- heavy footsteps
        drive.phase=drive.phase+drive.speed*dt/26*pi
        local stride=math.min(1,abs(drive.speed)/top)
        bob,roll=abs(sin(drive.phase))*1.6*stride,sin(drive.phase)*.011*stride
        local steps=math.floor(drive.phase/pi)
        if steps~=drive.steps then drive.steps,drive.shake=steps,stride end
    end
    drive.shake=drive.shake>.01 and drive.shake*math.exp(-5*dt) or 0
    outside.cf=C(drive.pos+V(0,bob,0))*A(0,drive.yaw,0)*A(0,0,roll)
end

---------------------------------------------------------------- screens waking up
local LIDS={{6.8,0},{7.15,.2},{7.4,0},{7.65,0},{8.05,.5},{8.25,.12},{8.9,1.02}}
local DAWN={   -- time, sky, horizon, water
    {4.4,rgb(5,9,24),rgb(10,26,52),rgb(5,12,26)},
    {5.2,rgb(18,30,84),rgb(38,112,150),rgb(12,40,78)},
    {5.9,rgb(62,74,150),rgb(255,166,98),rgb(58,62,122)},
    {6.6,rgb(150,214,226),rgb(255,244,220),rgb(126,206,208)},
}
local AWAKE_AT=9
local function keys(t,list)
    local last=list[1]
    for _,key in ipairs(list) do
        if t<key[1] then return mix(last[2],key[2],ramp(t,last[1],key[1])) end
        last=key
    end
    return last[2]
end

local switchAt                          -- set while swapping city and real world
local switched=false
local function drawWake(t,camera)
    -- effects hang on the nose of the plug, so they stay put when you turn your head
    local f=camera.CFrame:VectorToObjectSpace(cab.LookVector)
    local ahead=f.Z<-.05
    local K=screen.K
    local cx,cy=ahead and f.X/-f.Z*K or 0,ahead and -f.Y/-f.Z*K or 0
    local spread,close=ramp(t,3.2,4),ramp(t,4.55,5.05)
    local flow=math.max(0,t-3.4)^2.1*.42
    local color=AMBER:Lerp(TEAL,ramp(t,3.5,4.4))
    for i,line in ipairs(screen.lines) do
        line.Visible=t<5.1 and t>2.4 and (i==1 or spread>.01)
        if line.Visible then
            local y=(((i-1)/#screen.lines+flow)%1-.5)*2
            y=math.sign(y)*abs(y)^1.8*.55*spread*(1-close)
            line.Position=UDim2.new(.5,0,.5+y,cy)
            line.Size=UDim2.new(ramp(t,2.45,3.15),0,0,2+9*abs(y))
            line.BackgroundTransparency=.05+.5*spread*(1-close)*abs(sin(i*2.3+t*5))
            line.BackgroundColor3=color
        end
    end
    local dawn=t>4.4
    screen.wash.Visible=dawn
    if dawn then
        local a,b=DAWN[1],DAWN[2]
        for i=2,#DAWN-1 do if t>DAWN[i][1] then a,b=DAWN[i],DAWN[i+1] end end
        local k=ramp(t,a[1],b[1])
        local top,mid,low=a[2]:Lerp(b[2],k),a[3]:Lerp(b[3],k),a[4]:Lerp(b[4],k)
        local look=camera.CFrame.LookVector
        local horizon=math.clamp(look.Y/math.sqrt(math.max(1e-4,1-look.Y^2))/screen.T/2,-1.5,1.5)
        screen.wash.Position=UDim2.fromScale(0,.5+horizon)
        screen.washColor.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,top),ColorSequenceKeypoint.new(.375,top),ColorSequenceKeypoint.new(.498,mid),
            ColorSequenceKeypoint.new(.505,low:Lerp(mid,.45)),ColorSequenceKeypoint.new(.625,low),ColorSequenceKeypoint.new(1,low),
        })
        screen.wash.BackgroundTransparency=1-ramp(t,4.4,5)*(1-ramp(t,6.6,6.88))
    end
    for i,r in ipairs(screen.rings) do
        local ring,stroke=r[1],r[2]
        ring.Visible=dawn and ahead
        if ring.Visible then
            local age=(i/#screen.rings+math.max(0,t-4.4)^1.7*.36)%1
            local radius=tan(rad(3)+age^1.25*rad(66))*K
            ring.Position=UDim2.new(.5,cx,.5,cy)
            ring.Size=UDim2.fromOffset(radius*2,radius*2)
            stroke.Color=TEAL:Lerp(WHITE,ramp(t,5.2,6.1))
            stroke.Thickness=2+7*age
            stroke.Transparency=1-math.min(1,age*6)*(1-age^3)*(1-screen.wash.BackgroundTransparency)*.9
        end
    end
end

local slow,cleared,clearParts=0,false,nil
local function clearSeat()               -- look right down or behind and seat and body step out of the way
    local behind=abs((lookYaw+180)%360-180)
    local limit=cleared and 40 or 48                     -- a little slack, so it doesn't flicker at the edge
    local want=Config.ClearSeat and stage=="linked" and awake and (lookPitch<-limit or behind>(cleared and 88 or 96))
    if want==cleared then return end
    cleared=want
    if not clearParts then
        clearParts={}
        for _,g in ipairs({plug.sled,plug.crown}) do
            for _,p in ipairs(g:GetDescendants()) do
                if p:IsA("BasePart") and p.Transparency<1 then table.insert(clearParts,p) end
            end
        end
    end
    if plug.displays then plug.displays.Parent=not cleared and plug.model or nil end
    if #clearParts>1200 then             -- wedge fallback: too many pieces to touch one by one
        local parent=not cleared and plug.model or nil
        plug.sled.Parent,plug.crown.Parent=parent,parent
    else
        for _,p in ipairs(clearParts) do p.LocalTransparencyModifier=cleared and 1 or 0 end
    end
end

local exitPrompt,worldPrompt,boardPrompt,hatchPrompt
local function display(dt)
    if dead or not base or not pilot then return end
    dt=math.min(dt,.1)
    local camera=workspace.CurrentCamera
    if not camera then return end
    -- look
    if stage=="linked" or stage=="sealing" then
        if not touchMode and Input.MouseEnabled then
            Input.MouseBehavior=Enum.MouseBehavior.LockCenter
            Input.MouseIconEnabled=false
            local move=Input:GetMouseDelta()
            lookYaw,lookPitch=lookYaw-move.X*Config.LookSpeed,lookPitch-move.Y*Config.LookSpeed
        end
        if Input.GamepadEnabled then
            for _,input in ipairs(Input:GetGamepadState(Enum.UserInputType.Gamepad1)) do
                if input.KeyCode==Enum.KeyCode.Thumbstick2 and input.Position.Magnitude>.15 then
                    lookYaw,lookPitch=lookYaw-input.Position.X*120*dt,lookPitch+input.Position.Y*90*dt
                end
            end
        end
    end
    lookPitch=math.clamp(lookPitch,-88,85)

    -- first person from the seat, nothing else
    local eye=cab*C(EYE+V(0,-drive.shake*.03,0))*A(0,rad(lookYaw),0)*A(rad(lookPitch-drive.shake*.6),0,0)
    camera.CameraType=Enum.CameraType.Scriptable
    local arrive=stage=="boarding" and ease(pilot.phase) or 1
    camera.FieldOfView=mix(savedCam.fov,Config.Fov,arrive)
    camera.CFrame=arrive<1 and savedCam.cf:Lerp(eye,arrive) or eye
    for _,b in ipairs(pilot.body) do
        local want=(b.head and arrive>.45 or cleared) and 1 or 0
        if b.part.LocalTransparencyModifier~=want then b.part.LocalTransparencyModifier=want end
    end
    clearSeat()
    if not immersed then return end
    local now=os.clock()
    local t=2.2+(now-wakeAt)*Config.WakeSpeed
    if not cleared then drawScreens(dt,t) end
    if screen.clear then return end

    -- the 360 screen turns with the pilot's eyes
    fitScreen(camera)
    showPanels(t>6.9)
    aimScreen(camera)
    awake=t>=AWAKE_AT
    if t<6.95 then drawWake(t,camera) end
    if screen.lit~=1 or t<AWAKE_AT+.8 then
        local lit=ramp(t,8.8,9.5)
        screen.lit=lit
        for _,p in ipairs(screen.panels) do
            p.mono.BackgroundTransparency=lit
            p.view.ImageColor3=rgb(54,150,146):Lerp(WHITE,lit)
            p.flash.BackgroundTransparency=1-1.8*lit*(1-lit)
        end
    end
    local open=keys(t,LIDS)
    if switchAt then
        local s=now-switchAt
        if s>.32 and not switched then
            switched=true
            world=world=="City" and "Real" or "City"
            if world=="Real" and Config.RealView=="Direct" then
                switchAt=nil
                useStudio(true)
                return
            end
            showWorld()
            screen.lit,screen.showing,screen.aspect=nil,nil,nil
            fitScreen(camera)
            showPanels(true)
            aimScreen(camera)
        end
        open=s<.3 and 1.02*(1-ease(s/.3)) or 1.02*ramp(s,1,1.6)
        if s>1.6 then switchAt=nil end
    end
    if stage=="leaving" then open=math.min(open,1-ease(stageTime/.3)) end
    if screen.open~=open or screen.panels[1].mask then
        screen.open=open
        setLids(open)
    end

    if world=="City" then
        for _,copy in pairs(cities) do moveTraffic(copy.Traffic,now) end
        hazeCity(40)
    else
        local boost=(t<6.8 or switchAt) and 4 or 1       -- fill the screen quickly while it is still covered
        sweep(boost)
        sweepGround(boost)
        moveCopies()
    end
    slow=slow+dt
    if slow>1 then
        slow=0
        if world=="Real" then
            chooseRigs()
            matchLight()
        end
    end
    watchFrameRate(dt)
end

---------------------------------------------------------------- boarding and leaving
local function setStage(name)
    stage,stageTime=name,0
end
local function reset()                   -- straight back to normal, from anywhere
    if immersed then useStudio(false) end
    switchAt,awake=nil,false
    pulls,looking={},nil
    drive.L,drive.R,drive.throttle,drive.turn,drive.shake=0,0,0,0,0
    if cleared then
        cleared=false
        plug.sled.Parent,plug.crown.Parent=plug.model,plug.model
        if plug.displays then plug.displays.Parent=plug.model end
        for _,p in ipairs(clearParts) do p.LocalTransparencyModifier=0 end
    end
    for _,gui in ipairs(ui.guis) do gui.Enabled=false end
    if pilot then
        releasePilot()
        restoreCam()
    end
    setStage("out")
    if base then placeCabin() end
end
local function board()
    if stage~="out" or not base or not root or not humanoid or humanoid.Health<=0 then return end
    target=1
    setStage("opening")
end
local function leave()
    if stage~="linked" then return end
    setStage("leaving")
end
local function switchWorld()
    if stage~="linked" or switchAt then return end
    if screen.clear then                                 -- coming back from clear walls
        world="City"
        useStudio(true)
        screen.open=nil
        return
    end
    if not awake then return end
    switchAt,switched=os.clock(),false
end

local function update(dt)
    dt=math.min(dt,.1)
    if pilot and (not pilot.hrp.Parent or pilot.hum.Health<=0) then reset() return end
    stageTime=stageTime+dt
    if target~=progress then
        local step=dt/math.max(.3,Config.HatchSeconds)
        progress=progress+math.clamp(target-progress,-step,step)
        if abs(progress-target)<.00001 then progress=target end
        if not immersed then mechanics(false) end
    end
    if stage=="opening" and progress>.72 then            -- wide enough to climb in
        if beginPilot() then setStage("boarding") else setStage("out") end
    elseif stage=="boarding" then
        pilot.phase=math.min(1,stageTime/.85)
        if stageTime>.95 then
            measureEye()
            target=0
            setStage("sealing")
        end
    elseif stage=="sealing" and progress==0 then
        wakeAt,awake=os.clock(),false
        screen.open,screen.lit=nil,nil
        useStudio(true)
        if screen.clear then awake=true end
        setStage("linked")
    elseif stage=="leaving" then
        if immersed and stageTime>.32 then
            useStudio(false)
            switchAt,awake=nil,false
            target=1
        elseif not immersed and progress>.72 then
            pilot.leaveAt=pilot.leaveAt or stageTime
            pilot.phase=math.max(0,1-(stageTime-pilot.leaveAt)/.6)
            if pilot.phase==0 then
                reset()
                task.delay(1.2,function() if stage=="out" and not dead then target=0 end end)
            end
        end
    end
    if pilot then
        driveStep(dt)
        poseStep()
    end
end

---------------------------------------------------------------- prompts, the only interface
local spots={}
local function prompt(name,parent,action,keyCode,pad,offset,callback)
    local spot=box(parent,V(.2,.2,.2),C(),INK)
    spot.Name,spot.Transparency=name.." prompt",1
    local p=create("ProximityPrompt",spot,{
        Name=name,ActionText=action,ObjectText="Entry plug",KeyboardKeyCode=keyCode,GamepadKeyCode=pad,
        MaxActivationDistance=14,RequiresLineOfSight=false,Exclusivity=Enum.ProximityPromptExclusivity.AlwaysShow,
        UIOffset=Vector2.new(0,offset),Enabled=false,
    })
    listen(p.Triggered,callback)
    spots[name]=spot
    return p
end
local function hatch()
    if stage=="out" and base then target=1-target end
end
local function sideways(p,x) p.UIOffset=Vector2.new(x,0) return p end
boardPrompt=prompt("Board",plug.model,"Board",Enum.KeyCode.E,Enum.KeyCode.ButtonX,0,board)
hatchPrompt=prompt("Hatch",plug.model,"Open hatch",Enum.KeyCode.H,Enum.KeyCode.ButtonY,-76,hatch)
exitPrompt=sideways(prompt("Exit",plug.model,"Exit",Enum.KeyCode.E,Enum.KeyCode.ButtonB,0,leave),-105)
worldPrompt=sideways(prompt("World",plug.model,"Real world",Enum.KeyCode.R,Enum.KeyCode.ButtonY,0,switchWorld),105)

local function updatePrompts()
    if not base then return end
    local out=stage=="out" and character~=nil
    if spots.Board.CFrame.Position~=(base*C(0,-1,3.35)).Position then
        spots.Board.CFrame,spots.Hatch.CFrame=base*C(0,-1,3.35),base*C(0,-1,3.35)
    end
    set(boardPrompt,"Enabled",out)
    set(hatchPrompt,"Enabled",out)
    set(hatchPrompt,"ActionText",target==1 and "Close hatch" or "Open hatch")
    -- inside: shown for the first moments, afterwards whenever you glance down at the controls
    local inside=stage=="linked" and (awake or screen.clear) and (lookPitch<-16 and lookPitch>-60 or os.clock()-wakeAt<14)
    set(exitPrompt,"Enabled",inside)
    set(worldPrompt,"Enabled",inside and not switchAt)
    set(worldPrompt,"ActionText",world=="City" and "Show real world" or "Show fake city")
    if inside then
        set(spots.Exit,"CFrame",cab*C(0,-.62,2.15))
        set(spots.World,"CFrame",cab*C(0,-.62,2.15))
    end
end

---------------------------------------------------------------- start up and clean up
if Config.Solid then
    solidShell=create("Part",nil,{Name="Solid shell",Shape=Enum.PartType.Cylinder,Size=V(74,8.3,8.3),Anchored=true,Transparency=1,
        CanCollide=true,CanTouch=false,CanQuery=false,CastShadow=false})
    solidShell.Parent=plug.model
end
plug.seams.Parent=nil
buildWake()
buildScreens()
if plug.displays then plug.displays.Parent=plug.model end
level=Config.Quality=="Auto" and (Input.TouchEnabled and 3 or 4) or math.clamp(tonumber(Config.Quality) or 3,1,4)
for _,d in ipairs(workspace:GetDescendants()) do learn(d) end
listen(workspace.DescendantAdded,learn)

local function dispose()
    if dead then return end
    dead=true
    for _,connection in ipairs(links) do connection:Disconnect() end
    Run:UnbindFromRenderStep(KEY)
    reset()
    for _,g in ipairs({plug.model,plug.sled,plug.crown,plug.hull,plug.lid,plug.tub,plug.stand,plug.seams,screen.sheet,city or screen.sheet}) do g:Destroy() end
    for _,p in ipairs(screen.panels) do p.part:Destroy() end
    if plug.displays then plug.displays:Destroy() end
    setFinish(false)
    for gui in pairs(surfaces) do gui:Destroy() end
    if UI.Parent then UI:Destroy() end
end
listen(release.Event,dispose)
if typeof(script)=="Instance" and script:IsA("LuaSourceContainer") then listen(script.Destroying,dispose) end

listen(Input.InputBegan,function(i,processed)
    if processed or Input:GetFocusedTextBox() then return end
    if i.KeyCode==Enum.KeyCode.B and stage=="out" then place()
    elseif i.KeyCode==Enum.KeyCode.X and pilot then reset() end
end)
listen(Input.JumpRequest,function()
    if stage=="linked" and (awake or screen.clear) then leave() end
end)
listen(Run.PreSimulation,function(dt)
    if not base or dead then return end
    local ok,err=pcall(update,dt)
    if not ok then reset() report("Stopped",err) end
    updatePrompts()
end)
Run:BindToRenderStep(KEY,Enum.RenderPriority.Camera.Value+1,function(dt)
    local ok,err=pcall(display,dt)
    if not ok then reset() report("Stopped while drawing",err) end
end)

local death
local function detach(c)
    if c~=character then return end
    reset()
    if death then death:Disconnect() death=nil end
    character,root,humanoid,base=nil,nil,nil,nil
    plug.model.Parent=nil
end
local function attach(c)
    if character==c or dead then return end
    if character then detach(character) end
    character=c
    local hrp=c:WaitForChild("HumanoidRootPart",15)
    local hum=c:WaitForChild("Humanoid",15)
    if dead or character~=c or c~=player.Character then return end
    if not hrp or not hum then report("Not placed","your character has no HumanoidRootPart or Humanoid") return end
    root,humanoid=hrp,hum
    death=listen(hum.Died,function() detach(c) end)
    progress=Config.StartOpen and 1 or 0
    target=progress
    -- wait until you have landed: right after spawning you can still be somewhere else for a moment
    for _=1,60 do
        if hum.FloorMaterial~=Enum.Material.Air then break end
        task.wait(.05)
    end
    if not dead and character==c and root and root.Parent then
        place()
        print("[Entry Plug] ready, "..math.floor((plug.model:GetPivot().Position-root.Position).Magnitude).." studs from you")
    end
end
listen(player.CharacterRemoving,detach)
listen(player.CharacterAdded,attach)
if player.Character then attach(player.Character) end
