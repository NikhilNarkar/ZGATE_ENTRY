//@AccessControl.authorizationCheck: #NOT_REQUIRED
//@EndUserText.label: 'Gate entry consumption'
//@Metadata.ignorePropagatedAnnotations: true
//@Metadata.allowExtensions: true
//define root view entity ZC_GATEENTRY_hdr
//  provider contract transactional_query
//  as projection on ZI_GATEENTRY_hdr
//{
//  key zid,    
//  @EndUserText.label: 'Gate Entry No'    
//      Zgate,
//  @EndUserText.label: 'Plant'
//  @ObjectModel.text.element: ['PlantName']
//      Plant,
//      
//    @EndUserText.label: 'Purchase Order'
//
//  ebeln,
//  @EndUserText.label: 'Plant Name'
//      _Plant.PlantName as PlantName,    
//  @EndUserText.label: 'Gate in Date'    
//      Gateindt,
//  @EndUserText.label: 'Gate in time'    
//      Gateinout,
//  @EndUserText.label: 'Gate out Date'    
//      Gateoutdt,
//  @EndUserText.label: 'Gate out time'  
//      Gateoutout,
//      Vehno,
//      Oname,
//      Drvlicen,
//      Remark,
//      Bill,
//      Tare,
//      Gross,
//      Net,
//      pack,
//      Chk,
//      mblnr,
//      gjahr,
//      bukrs,
//      trans,
//      base64,
//      party,
//      vehicletype,
//      netwtbypass,
//      container,
//      IsGateOutHidden,
//      _Image.PicUrl,
//      _Image
//}



@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Gate entry consumption'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define root view entity ZC_GATEENTRY_hdr
  provider contract transactional_query
  as projection on ZI_GATEENTRY_hdr
{
  key zid,
      @EndUserText.label: 'Gate Entry No'
      Zgate,
      @EndUserText.label: 'Plant'
      @ObjectModel.text.element: ['PlantName']
      Plant,
      @EndUserText.label: 'Purchase Order'
      ebeln,
      @EndUserText.label: 'Plant Name'
      _Plant.PlantName as PlantName,
      @EndUserText.label: 'Gate in Date'
      Gateindt,
      @EndUserText.label: 'Gate in time'
      Gateinout,
      @EndUserText.label: 'Gate out Date'
      Gateoutdt,
      @EndUserText.label: 'Gate out time'
      Gateoutout,
      Vehno,
      Oname,
      Drvlicen,
      Remark,
      Bill,
//      Tare,
//      Gross,
//      Net,
      @UI.fieldGroup: [{ qualifier: 'GateEntry', position: 100, label: 'Gross Weight' }]
      @UI.identification: [{ position: 100, label: 'Gross Weight' }]
      Gross,

      @UI.fieldGroup: [{ qualifier: 'GateEntry', position: 110, label: 'Tare Weight' }]
      @UI.identification: [{ position: 110, label: 'Tare Weight' }]
      Tare,

      @UI.fieldGroup: [{ qualifier: 'GateEntry', position: 120, label: 'Net Weight' }]
      @UI.identification: [{ position: 120, label: 'Net Weight' }]
      Net,
      Chk,
      mblnr,
      gjahr,
      bukrs,
      trans,
      base64,
      party,
      container,
      IsGateOutHidden,
      _Image.PicUrl,
      _Image
}
