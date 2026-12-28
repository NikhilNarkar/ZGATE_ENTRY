@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'gate out header'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
define root view entity ZI_GATEENTRY_HDR_S
  as select from ztgate_hdr_s
  association [0..1] to ZC_IMAGE_VIEWI as _Image on _Image.Text = 'GATE'
  association [0..1] to I_Plant        as _Plant on $projection.Plant = _Plant.Plant
{
  key zid,
      zgate      as Zgate,
      plant      as Plant,
      vbeln,
      gateindt   as Gateindt,
      gateinout  as Gateinout,
      gateoutdt  as Gateoutdt,
      gateoutout as Gateoutout,
      vehno      as Vehno,
      oname      as Oname,
      drvlicen   as Drvlicen,
      remark     as Remark,
      bill       as Bill,
      tare       as Tare,
      gross      as Gross,
      net        as Net,
      pack       as pack,
      chk        as Chk,
      chk1       as Chk1,
      trans,
      created_by,
      party,
      container,
      vehicletype,
      material,
      _Image,
      _Plant
}
