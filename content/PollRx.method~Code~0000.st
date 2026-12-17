(* Method: FB_SP_Socket.PollRx *)

PollRx := FALSE;

IF m_bRecvEn AND m_fbRecv.NDR THEN
    iGot := TO_DINT(m_fbRecv.DATA_CNT);
    IF iGot > c_iRxBufMax THEN
        iGot      := c_iRxBufMax;
        m_bRxLost := TRUE;
    END_IF
    IF iGot > DINT#0 THEN
        m_iRxTotal := iGot;
        m_iRxCur   := DINT#0;
    END_IF
END_IF

IF (NOT m_bPend) AND (m_iRxCur < m_iRxTotal) THEN
    iChunk := m_iRxTotal - m_iRxCur;
    IF iChunk > c_iSliceMax THEN
        iChunk := c_iSliceMax;
    END_IF
    out_sRx := '';
    FOR iCpy := (m_iRxCur + DINT#1) TO (m_iRxCur + iChunk) DO
//        out_sRx := CONCAT(out_sRx, FUN_SP_ByteCh(m_abTmp[iCpy])); // TODO
        out_sRx := CONCAT(out_sRx, TO_STRING(m_abTmp[iCpy], '{0:C}')); 
    END_FOR
    m_iRxCur  := m_iRxCur + iChunk;
    m_uiRxLen := TO_UINT(iChunk);
    m_bPend   := TRUE;
    PollRx    := TRUE;
END_IF
