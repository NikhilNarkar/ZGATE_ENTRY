//@AccessControl.authorizationCheck: #NOT_REQUIRED
//@EndUserText.label: 'RGP/NRGP consumption view'
//@Metadata.ignorePropagatedAnnotations: true
//@Metadata.allowExtensions: true
//define view entity ZC_GATEENTRY_itm_R
//  as projection on ZI_GATEENTRY_itm_R
//{
//  key Zid,
//  key ItemUuid,   
//  Matnr,
//  ChallanNo,
//  Posnr,
//  Mblnr,
//  Zeile,
//  Zgate,
//  Maktx,
//  Charg,
// 
//  Werks,
//
//                                 
//
//  Quantity,
//  Uom,
//  Value,
//  ReturnDate,
//  ReturnQty,
//  BalanceQty,
//  Remarks,
//  CreatedBy,
//  CreatedOn,
//  LastChangedBy,
//  LastChangedOn,
//  Gatetype,
//
//  _ADV_HEADr : redirected to parent ZC_GATEENTRY_hdr_R
//}

@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'RGP/NRGP consumption view'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define view entity ZC_GATEENTRY_itm_R
  as projection on ZI_GATEENTRY_itm_R
{
  key Zid,
  key ItemUuid,
      Matnr,
      ChallanNo,
      Posnr,
      Mblnr,
      Zeile,
      Zgate,
      Maktx,
      Charg,
      @ObjectModel.text.element: ['PlantName']
      Werks,
      _Plant.PlantName as PlantName,
      Quantity,
      Uom,
      Value,
      ReturnDate,
      ReturnQty,
      BalanceQty,
      Remarks,
      CreatedBy,
      CreatedOn,
      LastChangedBy,
      LastChangedOn,
      Gatetype,

      _ADV_HEADr : redirected to parent ZC_GATEENTRY_hdr_R
}
