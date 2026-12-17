(* Method: FB_SP_Robot.Configure *)

Configure := ET_SP_RetCode#Done;
IF (iRobot < SINT#1) OR (iRobot > c_siRobots) THEN
    Configure := ET_SP_RetCode#ErrParam;
    RETURN;
END_IF
IF (stIn.uiNumTools < UINT#1) OR (stIn.uiNumTools > TO_UINT(c_siTools)) THEN
    Configure := ET_SP_RetCode#ErrParam;
    RETURN;
END_IF
IF (stIn.uiMaxGrip < UINT#1) OR (stIn.uiMaxGrip > TO_UINT(c_siCups)) THEN
    Configure := ET_SP_RetCode#ErrParam;
    RETURN;
END_IF

stCfg    := stIn;
m_iRob   := iRobot;
m_bCfgOk := TRUE;

eRc := m_Tool.Configure(stIn.astTools, iRobot);
IF eRc <> ET_SP_RetCode#Done THEN
    Configure := eRc;
END_IF
