(* Method: FB_SP_ToolCtl.AutoCh *)

iR     := FUN_SP_ClampI(TO_DINT(m_iRob), DINT#1, TO_DINT(c_siRobots));
iT     := FUN_SP_ClampI(TO_DINT(iTool), DINT#1, TO_DINT(c_siTools));
AutoCh := TO_UINT((iR - DINT#1) * TO_DINT(c_siTools) + iT);
