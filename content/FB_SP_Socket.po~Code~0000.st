(* POU: FB_SP_Socket *)

bConn := FALSE;

IF NOT bOpen THEN
    m_bSockAct := FALSE;
    m_bRecvEn  := FALSE;
    m_bSendArm := FALSE;
    m_bSendExe := FALSE;
    m_bPend    := FALSE;
    m_iRxTotal := DINT#0;
    m_iRxCur   := DINT#0;
    m_uiRxLen  := UINT#0;
    m_bRxLost  := FALSE;
    uiErr      := UINT#0;
    eState     := ET_SP_SocketState#Closed;
END_IF

(* 1) State machine (Fault drops ACTIVATE and retries after backoff) --------- *)
CASE eState OF
    ET_SP_SocketState#Closed:
        m_bSockAct := FALSE;
        m_bRecvEn  := FALSE;
        m_bSendExe := FALSE;
        IF bOpen AND (uiPort > UINT#0) AND (LEN(sHost) > INT#0) THEN
            m_bSockAct := TRUE;
            m_udiConn  := udiTickMs;
            uiErr      := UINT#0;
            eState     := ET_SP_SocketState#Connecting;
        END_IF

    ET_SP_SocketState#Connecting:
        m_bSockAct := TRUE;
        IF m_fbSock.ERROR THEN
            m_bSockAct := FALSE;
            m_udiFault := udiTickMs;
            uiErr      := UINT#1;
            eState     := ET_SP_SocketState#Fault;
        ELSIF m_fbSock.ACTIVE THEN
            eState      := ET_SP_SocketState#Connected;
            m_bRecvEn   := FALSE;
            m_hSockPrev := m_fbSock.HANDLE;
        ELSIF (tTimeout > T#0ms) AND ((udiTickMs - m_udiConn) > TO_UDINT(TO_DINT(tTimeout))) THEN
            m_bSockAct := FALSE;
            m_udiFault := udiTickMs;
            uiErr      := UINT#2;
            eState     := ET_SP_SocketState#Fault;
        END_IF

    ET_SP_SocketState#Connected:
        m_bSockAct := TRUE;
        IF m_fbSock.ERROR OR (NOT m_fbSock.ACTIVE) THEN
            m_bSockAct := FALSE;
            m_bRecvEn  := FALSE;
            m_bSendExe := FALSE;
            m_udiFault := udiTickMs;
            uiErr      := UINT#1;
            eState     := ET_SP_SocketState#Fault;
        ELSE
            bConn := TRUE;
            IF m_fbSock.HANDLE <> m_hSockPrev THEN
                m_hSockPrev := m_fbSock.HANDLE;
                m_bRecvEn   := FALSE;
                m_bSendExe  := FALSE;
            END_IF
        END_IF

    ET_SP_SocketState#Fault:
        m_bSockAct := FALSE;
        m_bRecvEn  := FALSE;
        m_bSendExe := FALSE;
        IF bOpen AND (NOT m_fbSock.ACTIVE) AND ((udiTickMs - m_udiFault) >= c_udiRetryMs) THEN
            eState := ET_SP_SocketState#Closed;
        END_IF
END_CASE

(* 2) Firmware socket manager ------------------------------------------------ *)
m_fbSock(
    ACTIVATE     := m_bSockAct,
    IS_SRV       := FALSE,
    BIND_IP      := '',
    BIND_PORT    := UINT#0,
    DEST_IP      := sHost,
    DEST_PORT    := uiPort,
    CONNECT_INFO := m_stConn,
    START_TLS    := FALSE
);
m_hSock := m_fbSock.HANDLE;

(* 3) Transmit staging (pure table lookup, IEC MID(IN, L, P) order) ---------- *)
IF bSend AND (NOT m_bSendPrev) AND bConn AND (NOT m_bSendExe) THEN
    m_n := TO_DINT(LEN(sTx));
    IF m_n > c_iTxMax THEN
        m_n := c_iTxMax;
    END_IF
    FOR m_i := DINT#1 TO m_n DO
        m_sCh := MID(sTx, INT#1, TO_INT(m_i));
        IF m_sCh = '$R' THEN
            m_abTx[m_i] := BYTE#13;
        ELSIF m_sCh = '$N' THEN
            m_abTx[m_i] := BYTE#10;
        ELSIF m_sCh = '$T' THEN
            m_abTx[m_i] := BYTE#9;
        ELSIF m_sCh = ' ' THEN
            m_abTx[m_i] := BYTE#32;
        ELSIF LEN(m_sCh) > INT#0 THEN
            m_iAsc := FIND(c_sAscii95, m_sCh);
            IF m_iAsc > INT#0 THEN
                m_abTx[m_i] := TO_BYTE(TO_UINT(m_iAsc + INT#31));
            ELSE
                m_abTx[m_i] := BYTE#63;
            END_IF
        ELSE
            m_abTx[m_i] := BYTE#32;
        END_IF
    END_FOR
    m_udiTxLen := TO_UDINT(m_n);
    m_bSendArm := (m_n > DINT#0);
END_IF
m_bSendPrev := bSend;

IF m_bSendArm THEN
    m_bSendArm := FALSE;
    m_bSendExe := TRUE;
END_IF

m_fbSend(
    REQ         := m_bSendExe,
    HANDLE      := m_hSock,
    DATA_CNT    := m_udiTxLen,
    SEND_SECURE := FALSE,
    DATA        := m_abTx
);

IF m_bSendExe AND (m_fbSend.DONE OR m_fbSend.ERROR) THEN
    m_bSendExe := FALSE;
    IF m_fbSend.ERROR THEN
        m_bSockAct := FALSE;
        m_udiFault := udiTickMs;
        uiErr      := UINT#3;
        eState     := ET_SP_SocketState#Fault;
    END_IF
END_IF

(* 4) Receive block (held FALSE while m_abTmp still holds unconsumed slices) - *)
IF bConn AND (NOT m_bPend) AND (m_iRxCur >= m_iRxTotal) THEN
    m_bRecvEn := TRUE;
ELSE
    m_bRecvEn := FALSE;
END_IF

m_fbRecv(
    EN_R           := m_bRecvEn,
    HANDLE         := m_hSock,
    EXP_DATA_CNT   := UDINT#0,
    RECEIVE_SECURE := FALSE,
    DATA           := m_abTmp
);

IF m_bRecvEn AND m_fbRecv.ERROR THEN
    m_bRecvEn  := FALSE;
    m_bSockAct := FALSE;
    m_udiFault := udiTickMs;
    uiErr      := UINT#4;
    eState     := ET_SP_SocketState#Fault;
END_IF

(* 5) Slice received bytes into out_sRx ------------------------------------- *)
THIS.PollRx();
