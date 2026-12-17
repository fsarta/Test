(* Method: FB_SP_Robot.SetBeltFrames *)

SetBeltFrames := ET_SP_RetCode#Done;
FOR i := SINT#1 TO c_siFeeds DO
    iSign := astTrk[i].iDir;
    IF iSign >= SINT#0 THEN
        iSign := SINT#1;
    ELSE
        iSign := SINT#-1;
    END_IF
    stFr.bUsed     := astTrk[i].bUsed;
    stFr.stWorld   := astTrk[i].stWorld;
    stFr.iDir      := iSign;
    stFr.rOrgX     := astTrk[i].stWorld.rDx;
    stFr.rOrgY     := astTrk[i].stWorld.rDy;
    stFr.rOrgZ     := astTrk[i].rZBelt;
    stFr.rZBelt    := astTrk[i].rZBelt;
    stFr.rPhi      := NORM_ANGLE_180(astTrk[i].stWorld.rRot - TO_LREAL(iSign) * 90.0);
    stFr.rSyncDist := astTrk[i].rWinStart;
    IF stFr.rSyncDist <= 0.0 THEN
        stFr.rSyncDist := 100.0;
    END_IF
    m_astBelt[i] := stFr;
END_FOR
