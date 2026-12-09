--!strict
-- Testes geométricos puros para áreas de ataque (chefes e mobs).

local Shapes = {}

export type ShapeSpec = {
	Shape: string, -- "Circle" | "Cone" | "Line" | "Arena"
	Range: number,
	Width: number?,
	Angle: number?,
}

-- origin: CFrame do atacante (ou centro); arenaCenter/arenaRadius só para "Arena"
function Shapes.Contains(spec: ShapeSpec, origin: CFrame, pos: Vector3, arenaCenter: Vector3?, arenaRadius: number?): boolean
	local flat = Vector3.new(pos.X - origin.Position.X, 0, pos.Z - origin.Position.Z)
	if spec.Shape == "Circle" then
		return flat.Magnitude <= spec.Range
	elseif spec.Shape == "Cone" then
		if flat.Magnitude > spec.Range then
			return false
		end
		if flat.Magnitude < 1 then
			return true
		end
		local look = Vector3.new(origin.LookVector.X, 0, origin.LookVector.Z).Unit
		local angle = math.deg(math.acos(math.clamp(look:Dot(flat.Unit), -1, 1)))
		return angle <= (spec.Angle or 90) / 2
	elseif spec.Shape == "Line" then
		local localPos = origin:PointToObjectSpace(pos)
		return -localPos.Z >= 0 and -localPos.Z <= spec.Range and math.abs(localPos.X) <= (spec.Width or 4) / 2
	elseif spec.Shape == "Arena" then
		if not arenaCenter or not arenaRadius then
			return false
		end
		return (pos - arenaCenter).Magnitude <= arenaRadius
	end
	return false
end

return Shapes
