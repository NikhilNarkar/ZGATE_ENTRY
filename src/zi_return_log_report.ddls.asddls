@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Return History Log Report'
define root view entity ZI_RETURN_LOG_REPORT
  as select from ztret_log          as RetLog

    inner join   ZI_GATEENTRY_itm_R as Item   on RetLog.itemuuid = Item.ItemUuid
    inner join   ZI_GATEENTRY_hdr_R as Header on Item.Zid = Header.zid

{
  key RetLog.log_uuid    as LogUuid,
      RetLog.itemuuid    as ItemUuid,

      @Semantics.quantity.unitOfMeasure: 'Uom'
      RetLog.return_qty  as LogReturnQty,
      RetLog.return_date as LogReturnDate,
      RetLog.return_time as LogReturnTime,
      RetLog.created_by  as LogCreatedBy,
      RetLog.created_on  as LogCreatedOn,

      Item.Matnr         as Material,
      Item.Maktx         as MaterialDescription,
      @Semantics.quantity.unitOfMeasure: 'Uom'
      Item.Quantity      as TotalQuantity,
      @Semantics.quantity.unitOfMeasure: 'Uom'
      Item.BalanceQty    as CurrentBalanceQty,
      Item.Uom           as Uom,
      Item.Zeile         as ItemNumber,
      
      Header.RgpNo as R_NRGPno,
      Header.Zgate       as GateEntryNo,
      Header.Type        as GateType,
//      Header.Vendor      as Vendor,
      Header.Plant       as HeaderPlant,
      Header.Gateindt    as GateInDate
}
where 
Item.BalanceQty > 0.000
