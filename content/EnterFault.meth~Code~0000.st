(* Method: FB_SP_Robot.EnterFault *)

EnterFault := TRUE;
m_bFault   := TRUE;
m_uiErrId  := uiId;
m_bTrkPl   := FALSE;
m_bTrkReq  := FALSE;
m_eSt      := ET_SP_RobState#Fault;
m_Tool.AbortAll();
