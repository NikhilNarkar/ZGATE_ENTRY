@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'gate out header'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define root view entity ZC_GATEENTRY_hdr_S
  provider contract transactional_query
  as projection on ZI_GATEENTRY_HDR_S
{
  key zid,
      @EndUserText.label: 'Gate Entry No'
      Zgate,
      @EndUserText.label: 'Plant'
      @ObjectModel.text.element: ['PlantName']
      Plant,
      @EndUserText.label: 'Plant Name'
      _Plant.PlantName as PlantName,
            @EndUserText.label: 'Sales Order'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_SALESORDVH', element: 'SalesOrder' } }]
      vbeln,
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
      Tare,
      Gross,
      Net,
      pack,
      Chk,
      // Chk1 -> removed (Return Delivery)
      @EndUserText.label: 'Customer'
      trans,
      party,
      container,
      material,
      vehicletype,
      _Image.PicUrl,
      _Image
}
