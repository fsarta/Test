(* Method: FB_SP_Robot.CupPose *)

stCup.X := 0.0;
stCup.Y := 0.0;
stCup.Z := 0.0;
IF (uiTool >= UINT#1) AND (uiTool <= TO_UINT(c_siTools))
   AND (uiCup >= UINT#1) AND (uiCup <= TO_UINT(c_siCups)) THEN
    stCup := stCfg.astTools[uiTool].astCups[uiCup];
END_IF

stRes.X  := p3.X - ROT_2D_X(p3.Rz, stCup.X, stCup.Y);
stRes.Y  := p3.Y - ROT_2D_Y(p3.Rz, stCup.X, stCup.Y);
stRes.Z  := p3.Z - stCup.Z;
stRes.Rz := p3.Rz;
CupPose   := stRes;
