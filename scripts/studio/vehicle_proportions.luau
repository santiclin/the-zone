-- ART:vehicle_proportions
-- Пропорции техники ближе к настоящим; низ остаётся на месте.
local lib=game.ServerStorage.ZoneWorldAssets.PropMeshes
local K={Car=Vector3.new(.86,.84,1),Truck=Vector3.new(.74,.78,1),APC=Vector3.new(.76,.78,.96)}
local old={} for n,k in K do if not lib[n]:GetAttribute("Fitted") then old[n]=lib[n].Size lib[n].Size*=k lib[n]:SetAttribute("Fitted",true) end end
local c=0
for _,m in workspace.ZoneWorld:GetDescendants() do if m.Name=="Skin" and m:IsA("MeshPart") then for n,s in old do if m.MeshId==lib[n].MeshId and (m.Size-s).Magnitude<.01 then local dy=(s.Y-lib[n].Size.Y)/2 m.Size=lib[n].Size m.CFrame=m.CFrame-Vector3.new(0,dy,0) c+=1 end end end end
local out={c}
-- что за материал у домов рядом с костром
local seen={}
local rp=RaycastParams.new()
for x=20,60,4 do for y=14,20,2 do local r=workspace:Raycast(Vector3.new(x*.4,y,8),Vector3.new(x*.9-10,0,-60),rp) if r and r.Instance~=workspace.Terrain then local k=r.Instance.Name.." "..r.Instance.Material.Name.." "..tostring(r.Instance.Color).." "..r.Instance:GetFullName():sub(20) if not seen[k] then seen[k]=true table.insert(out,k.." "..tostring(r.Instance.Size)) end end end end
local cnt={} for _,p in workspace.ZoneWorld:GetDescendants() do if p:IsA("BasePart") and p.Transparency<1 then cnt[p.Material.Name]=(cnt[p.Material.Name] or 0)+1 end end for k,v in cnt do table.insert(out,k.."="..v) end
return table.concat(out,"\n")
