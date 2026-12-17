(* POU: FB_SP_DrvKeyence *)

m_Eng(
    bEnable     := bEnable,
    bTrig       := bTrig,
    udiTickMs   := udiTickMs,
    rBeltPos    := rBeltPos,
    eState      => eState,
    bDone       => bDone,
    bErr        => bErr,
    uiErr       => uiErr,
    bItemsAvail => bItemsAvail,
    out_stItem  => out_stItem,
    udiRspMs    => udiRspMs
);
