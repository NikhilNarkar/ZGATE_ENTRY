@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'RGP/NRGP ITEM TABLE'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_GATEENTRY_itm_R
  as select from ztgate_itm_r_n
  association        to parent ZI_GATEENTRY_hdr_R as _ADV_HEADr on $projection.Zid = _ADV_HEADr.zid
  association [0..1] to I_Plant                   as _Plant     on $projection.Werks = _Plant.Plant
{
  key ztgate_itm_r_n.zid         as Zid,
  key ztgate_itm_r_n.itemuuid    as ItemUuid,
      ztgate_itm_r_n.matnr       as Matnr,
      ztgate_itm_r_n.challanno   as ChallanNo,
      ztgate_itm_r_n.posnr       as Posnr,
      ztgate_itm_r_n.mblnr       as Mblnr,
      ztgate_itm_r_n.zeile       as Zeile,
      ztgate_itm_r_n.zgate       as Zgate,
      ztgate_itm_r_n.maktx       as Maktx,
      ztgate_itm_r_n.charg       as Charg,
      ztgate_itm_r_n.werks       as Werks,
      ztgate_itm_r_n.quantity    as Quantity,
      ztgate_itm_r_n.uom         as Uom,
      ztgate_itm_r_n.value       as Value,
      ztgate_itm_r_n.return_date as ReturnDate,
      ztgate_itm_r_n.return_qty  as ReturnQty,
      ztgate_itm_r_n.balance_qty as BalanceQty,
      ztgate_itm_r_n.remarks     as Remarks,
      @Semantics.user.createdBy: true
      created_by                 as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_on                 as CreatedOn,
      @Semantics.user.lastChangedBy: true
      last_changed_by            as LastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      last_changed_on            as LastChangedOn,
      ztgate_itm_r_n.gatetype    as Gatetype,

      _ADV_HEADr,
      _Plant
}
