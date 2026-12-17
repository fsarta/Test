(* POU: PRG_SP_TaskMain *)

uiMainDt := GVL_SP_Sync.uiMainDtMs;
IF uiMainDt = UDINT#0 THEN
    uiMainDt := UDINT#8;
END_IF

(* =========================================================================
   1) CONFIGURATION APPLICATION (dispatcher + system + TaskFast notify)
   ========================================================================= *)
IF m_bInit OR GVL_SP_Hmi.bApplyConfig THEN
    m_bInit                 := FALSE;
    GVL_SP_Hmi.bApplyConfig := FALSE;
    GVL_SP_Sync.udiCfgSeq   := GVL_SP_Sync.udiCfgSeq + UDINT#1;
    GVL_SP_Sync.bCfgPend    := TRUE;

    eRc := g_Disp.Configure(g_stShareCfg);

    FOR iD := DINT#1 TO TO_DINT(GC_BATCHES) DO
        eRc := g_Sys.SetBatch(TO_SINT(iD), g_astBatchDef[iD]);
    END_FOR

    FOR iD := DINT#1 TO TO_DINT(GC_ROBOTS) DO
        g_abCamOwnerCfg[1][iD] := g_astRobCfg[iD].abiCamOwner[1];
        g_abCamOwnerCfg[2][iD] := g_astRobCfg[iD].abiCamOwner[2];
        m_abSyncGrip[iD]       := FALSE;
        IF (g_astRobCfg[iD].eGripMode = ET_SP_GripMode#Sync) AND (g_astRobCfg[iD].uiMaxGrip > UINT#1) THEN
            FOR kD := DINT#1 TO TO_DINT(GC_TOOLS) DO
                IF g_astRobCfg[iD].astTools[kD].bUsed AND (g_astRobCfg[iD].astTools[kD].rMatchTol > 0.0) THEN
                    m_abSyncGrip[iD] := TRUE;
                    EXIT;
                END_IF
            END_FOR
        END_IF
    END_FOR

    GVL_SP_Sync.sLogMsg   := 'Configuration applied';
    GVL_SP_Sync.udiLogSeq := GVL_SP_Sync.udiLogSeq + UDINT#1;
    GVL_SP_Sync.bLogPend  := TRUE;
END_IF

(* =========================================================================
   2) PATTERN BATCH COMMAND DECODE -> SEQUENCE-COUNTED MAILBOX (feeds 1..8)
   ========================================================================= *)
IF (m_aiPattFeedMain[1] < SINT#1) OR (m_aiPattFeedMain[1] > GC_FEEDS) THEN
    m_aiPattFeedMain[1] := SINT#7;
END_IF
IF (m_aiPattFeedMain[2] < SINT#1) OR (m_aiPattFeedMain[2] > GC_FEEDS) THEN
    m_aiPattFeedMain[2] := SINT#8;
END_IF

FOR iFeedScan := SINT#1 TO GC_FEEDS DO
    IF g_Sys.audiPattStartSeq[iFeedScan] <> m_audiPattStartCons[iFeedScan] THEN
        m_audiPattStartCons[iFeedScan] := g_Sys.audiPattStartSeq[iFeedScan];
        iBatch := g_Sys.aiPattStartOut[iFeedScan];
        IF iBatch > SINT#0 THEN
            IF iFeedScan = SINT#7 THEN
                iSlotP := SINT#1;
            ELSIF iFeedScan = SINT#8 THEN
                iSlotP := SINT#2;
            ELSIF GVL_SP_Sync.stPattStat[1].eState <> ET_SP_BatchState#Running THEN
                iSlotP := SINT#1;
            ELSE
                iSlotP := SINT#2;
            END_IF
            m_aiPattFeedMain[iSlotP] := iFeedScan;
            bRc := g_Sys.GetBatchDef(iBatch);
            IF bRc THEN
                iD := FUN_SP_ClampI(TO_DINT(g_Sys.out_stBatchDef.uiPattId), DINT#1, TO_DINT(GC_PATT));
                bRc := g_Sys.GetBatchStat(iBatch);
                GVL_SP_Sync.stPattCmd[iSlotP].stDef       := g_Sys.out_stBatchDef;
                GVL_SP_Sync.stPattCmd[iSlotP].stPatt      := g_astPatt[iD];
                GVL_SP_Sync.stPattCmd[iSlotP].udiBatchId  := g_Sys.out_stBatchStat.udiBatchId;
                GVL_SP_Sync.stPattCmd[iSlotP].iBatch      := iBatch;
                GVL_SP_Sync.stPattCmd[iSlotP].iFeed       := iFeedScan;
                GVL_SP_Sync.stPattCmd[iSlotP].bStart      := TRUE;
                GVL_SP_Sync.stPattCmd[iSlotP].udiStartSeq := GVL_SP_Sync.stPattCmd[iSlotP].udiStartSeq + UDINT#1;
            END_IF
        END_IF
    END_IF

    IF g_Sys.audiPattAbortSeq[iFeedScan] <> m_audiPattAbortCons[iFeedScan] THEN
        m_audiPattAbortCons[iFeedScan] := g_Sys.audiPattAbortSeq[iFeedScan];
        IF m_aiPattFeedMain[1] = iFeedScan THEN
            iSlotP := SINT#1;
        ELSIF m_aiPattFeedMain[2] = iFeedScan THEN
            iSlotP := SINT#2;
        ELSIF iFeedScan = SINT#7 THEN
            iSlotP := SINT#1;
        ELSE
            iSlotP := SINT#2;
        END_IF
        GVL_SP_Sync.stPattCmd[iSlotP].iBatch      := g_Sys.aiPattAbortOut[iFeedScan];
        GVL_SP_Sync.stPattCmd[iSlotP].bAbort      := TRUE;
        GVL_SP_Sync.stPattCmd[iSlotP].udiAbortSeq := GVL_SP_Sync.stPattCmd[iSlotP].udiAbortSeq + UDINT#1;
    END_IF
END_FOR

iBatch := g_Sys.GetActiveBatch(m_aiPattFeedMain[1]);
IF iBatch > SINT#0 THEN 
    bRc := g_Sys.SyncBatchProgress(iBatch, GVL_SP_Sync.stPattStat[1]); 
END_IF
iBatch := g_Sys.GetActiveBatch(m_aiPattFeedMain[2]);
IF iBatch > SINT#0 THEN 
    bRc := g_Sys.SyncBatchProgress(iBatch, GVL_SP_Sync.stPattStat[2]); 
END_IF

(* =========================================================================
   3) DISPATCHER (decision layer)
   ========================================================================= *)
abiFeedOn[1] := g_astFeedCfg[1].bUsed; 
abiFeedOn[2] := g_astFeedCfg[2].bUsed;
abiFeedOn[3] := g_astFeedCfg[3].bUsed; 
abiFeedOn[4] := g_astFeedCfg[4].bUsed;
abiFeedOn[5] := g_astFeedCfg[5].bUsed; 
abiFeedOn[6] := g_astFeedCfg[6].bUsed;
abiFeedOn[7] := FALSE;                 
abiFeedOn[8] := FALSE;

g_Disp(stShare    := g_stShareCfg,
       aiOutfeed  := g_stShareCfg.aiOutfeedMap,
       abiFeedOn  := abiFeedOn,
       bEnable    := g_Sys.abDispatchOn,
       uiMaxGrip  := g_astRobCfg[1].uiMaxGrip,
       abSyncGrip := m_abSyncGrip,
       astFeedIo  := g_astFeedIo,
       astRobStat := g_astRobStat,
       stMbxIn    := g_stDispMbxIn);

(* =========================================================================
   3b) SYSTEM ORCHESTRATOR + HMI COMMAND CONSUMPTION
   ========================================================================= *)
stSysCmd             := GVL_SP_Hmi.g_hmiCmd;
GVL_SP_Hmi.g_hmiCmd.bStart      := FALSE;
GVL_SP_Hmi.g_hmiCmd.bStop       := FALSE;
GVL_SP_Hmi.g_hmiCmd.bPause      := FALSE;
GVL_SP_Hmi.g_hmiCmd.bResume     := FALSE;
GVL_SP_Hmi.g_hmiCmd.bReset      := FALSE;
GVL_SP_Hmi.g_hmiCmd.bClearItems := FALSE;

g_Sys(uiDtMs        := uiMainDt,
      bEStopOk      := GVL_SP_Io.bEStopOk AND GVL_SP_Io.bSafetyOk,
      stSysCfg      := g_stSysCfg,
      stCmd         := stSysCmd,
      astRobStat    := g_astRobStat,
      astFeedIo     := g_astFeedIo,
      abCamOwnerCfg := g_abCamOwnerCfg);

g_aiCamOwner := g_Sys.aiCamOwnerOut;

(* =========================================================================
   4) BOUNDED STATISTICS EVENT RING DRAIN (max 64 events/scan, zero WHILE)
   ========================================================================= *)
FOR iDrain := INT#1 TO TO_INT(GC_STAT_RING) DO
    IF GVL_SP_Sync.udiStatWr = GVL_SP_Sync.udiStatRd THEN
        EXIT;
    END_IF
    udiIdx := (GVL_SP_Sync.udiStatRd MOD GC_STAT_RING) + UDINT#1;
    eStEv  := GVL_SP_Sync.astStatEv[TO_DINT(udiIdx)];
    GVL_SP_Sync.udiStatRd := GVL_SP_Sync.udiStatRd + UDINT#1;

    IF eStEv.bCycle THEN
        bRc := g_Sys.AddCycleStat();
    ELSIF eStEv.bPlace THEN
        bRc := g_Sys.AddPlaceStat(eStEv.bOk, eStEv.iFeed);
    ELSE
        bRc := g_Sys.AddPickStat(eStEv.bOk, eStEv.iFeed);
    END_IF
END_FOR

(* =========================================================================
   5) SNAPSHOT PUBLICATIONS FOR PRG_SP_TaskSvc
   ========================================================================= *)
GVL_SP_Sync.stTotPub := g_Sys.stTot;
GVL_SP_Sync.rPphPub  := g_Sys.rPiecesPerH;
