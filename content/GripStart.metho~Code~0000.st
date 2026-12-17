(* Method: FB_SP_ToolCtl.GripStart *)

GripStart := ET_SP_RetCode#Done;
IF NOT m_bCfgOk THEN
    GripStart := ET_SP_RetCode#ErrState;
    RETURN;
END_IF
IF (iTool < SINT#1) OR (iTool > c_siTools) OR (NOT m_astCfg[iTool].bUsed) THEN
    GripStart := ET_SP_RetCode#ErrParam;
    RETURN;
END_IF
IF m_eOp <> SINT#0 THEN
    GripStart := ET_SP_RetCode#ErrBusy;
    RETURN;
END_IF

m_iTool := iTool;
m_eOp   := SINT#1;
m_bSync := FALSE;
m_uiT   := UDINT#0;
diMs    := TO_DINT(m_astCfg[iTool].tGrip);
IF diMs > DINT#0 THEN
    m_uiDur := TO_UDINT(diMs);
ELSE
    m_uiDur := UDINT#0;
END_IF
THIS.WritePlace(iTool, FALSE);
THIS.WritePick(iTool, TRUE);
