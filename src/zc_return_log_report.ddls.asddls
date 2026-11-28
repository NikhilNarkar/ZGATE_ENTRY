@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection : Return Log Report'
@Metadata.allowExtensions: true
define root view entity ZC_RETURN_LOG_REPORT
  as select from ZI_RETURN_LOG_REPORT
{
  key LogUuid,
      ItemUuid,
      LogReturnQty,
      LogReturnDate,
      LogReturnTime,
      LogCreatedBy,
      LogCreatedOn,
      Material,
      MaterialDescription,
      TotalQuantity,
      CurrentBalanceQty,
      Uom,
      ItemNumber,
      R_NRGPno,
      GateEntryNo,
      GateType,
//      Vendor,
      HeaderPlant,
      GateInDate
}
