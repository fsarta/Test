(* Method: FB_SP_VisionCam.ResetPolicy *)

m_bTrigReq     := FALSE;
m_bDelayRun    := FALSE;
m_bDelayDone   := FALSE;
m_bHasExtLatch := FALSE;
m_uiTrigHold   := UINT#0;
m_fbDelay(IN := FALSE, PT := T#0ms, Q => , ET => );
m_bHarvest     := FALSE;
m_bInit        := FALSE;
ResetPolicy    := TRUE;
