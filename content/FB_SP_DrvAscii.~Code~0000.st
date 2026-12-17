(* POU: FB_SP_DrvAscii *)

bDone        := FALSE;
bErr         := FALSE;
m_bSendPulse := FALSE;

IF NOT m_bCfgOk THEN
    eState      := ET_SP_VisionState#Offline;
    bItemsAvail := FALSE;
    RETURN;
END_IF

(* 1) Build trigger request on rising edge when link is Connected ------------ *)
IF bEnable THEN
    IF bTrig AND (NOT m_bTrigPrev) THEN
        IF (m_Sock.eState = ET_SP_SocketState#Connected)
           AND (eState <> ET_SP_VisionState#Triggered) THEN
            m_sTx        := THIS.BuildTrig();
            m_bSendPulse := TRUE;
            m_iCnt       := UINT#0;
            m_iRd        := UINT#0;
            bItemsAvail  := FALSE;
            m_sPend      := '';
            m_bEndSeen   := FALSE;
            m_udiTrig    := udiTickMs;
            m_udiLast    := udiTickMs;
            m_rTrigBelt  := rBeltPos;
            eState       := ET_SP_VisionState#Triggered;
        END_IF
    END_IF
END_IF
m_bTrigPrev := bTrig;

(* 2) Service TCP socket adapter --------------------------------------------- *)
m_Sock(
    bOpen     := bEnable,
    sHost     := stCfg.sIp,
    uiPort    := stCfg.uiPort,
    sTx       := m_sTx,
    bSend     := m_bSendPulse,
    tTimeout  := stCfg.tTimeout,
    udiTickMs := udiTickMs
);

(* 3) Map socket state to vision driver state -------------------------------- *)
IF NOT bEnable THEN
    eState       := ET_SP_VisionState#Offline;
    m_bFaultPrev := FALSE;
ELSIF m_Sock.eState = ET_SP_SocketState#Fault THEN
    eState := ET_SP_VisionState#Offline;
    IF NOT m_bFaultPrev THEN
        bErr      := TRUE;
        uiErr     := m_Sock.uiErr;
        IF uiErr = UINT#0 THEN
            uiErr := UINT#1;
        END_IF
        m_udiErrs := m_udiErrs + UDINT#1;
    END_IF
    m_bFaultPrev := TRUE;
ELSIF m_Sock.eState = ET_SP_SocketState#Connecting THEN
    eState       := ET_SP_VisionState#Connecting;
    m_bFaultPrev := FALSE;
ELSE
    m_bFaultPrev := FALSE;
    IF eState <> ET_SP_VisionState#Triggered THEN
        eState := ET_SP_VisionState#Online;
    END_IF
END_IF

(* 4) Accumulate and parse camera response ----------------------------------- *)
IF (eState = ET_SP_VisionState#Triggered) OR (LEN(m_sPend) > INT#0) THEN
    IF m_Sock.TakeRx() THEN
        m_sPend   := FUN_SP_VisAppend(m_sPend, m_Sock.out_sRx);
        m_udiLast := udiTickMs;
    END_IF

    (* Stream-parse complete lines while receiving so 50+ items never overflow m_sPend *)
    IF (FIND(m_sPend, '$R') > INT#0) OR (FIND(m_sPend, '$N') > INT#0) THEN
        FOR m_iStep := INT#1 TO c_iRxLoops DO
            IF NOT THIS.m_ParseLine() THEN
                EXIT;
            END_IF
        END_FOR
    END_IF

    IF eState = ET_SP_VisionState#Triggered THEN
        IF THIS.RespComplete() THEN
            m_sPend  := FUN_SP_VisAppend(m_sPend, '$N');
            udiRspMs := udiTickMs - m_udiTrig;

            FOR m_iStep := INT#1 TO c_iRxLoops DO
                IF NOT THIS.m_ParseLine() THEN
                    EXIT;
                END_IF
            END_FOR
            m_sPend    := '';
            m_bEndSeen := FALSE;

            bDone  := TRUE;
            eState := ET_SP_VisionState#Online;
            IF m_iCnt > UINT#0 THEN
                m_udiItems := m_udiItems + TO_UDINT(m_iCnt);
            ELSE
                bErr      := TRUE;
                uiErr     := UINT#4;
                m_udiErrs := m_udiErrs + UDINT#1;
            END_IF
        ELSIF (stCfg.tTimeout > T#0ms)
              AND ((udiTickMs - m_udiTrig) > TO_UDINT(TO_DINT(stCfg.tTimeout))) THEN
            bErr       := TRUE;
            uiErr      := UINT#2;
            m_udiErrs  := m_udiErrs + UDINT#1;
            m_sPend    := '';
            m_bEndSeen := FALSE;
            eState     := ET_SP_VisionState#Online;
        END_IF
    END_IF
END_IF

(* 5) Publish availability --------------------------------------------------- *)
bItemsAvail := (m_iCnt > UINT#0) AND (m_iRd < m_iCnt);
