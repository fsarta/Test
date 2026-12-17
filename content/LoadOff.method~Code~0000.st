(* Method: FB_SP_Robot.LoadOff *)

LoadOff := TRUE;
iFF     := TO_SINT(FUN_SP_ClampI(iFeed, DINT#1, TO_DINT(c_siFeeds)));
iT      := TO_SINT(FUN_SP_ClampI(TO_DINT(uiType), DINT#1, TO_DINT(c_siTypes)));
stCand  := stCfg.astOff[iFF][iT];

IF iT > SINT#1 THEN
    bHasOff := (ABS(stCand.rAppDx) > 1.0E-6) OR (ABS(stCand.rAppDy) > 1.0E-6)
               OR (ABS(stCand.rAppDz) > 1.0E-6) OR (ABS(stCand.rDepDx) > 1.0E-6)
               OR (ABS(stCand.rDepDy) > 1.0E-6) OR (ABS(stCand.rDepDz) > 1.0E-6)
               OR (ABS(stCand.rPtDz) > 1.0E-6);
    IF NOT bHasOff THEN
        stCand := stCfg.astOff[iFF][1];
    END_IF
END_IF
m_stOff := stCand;
