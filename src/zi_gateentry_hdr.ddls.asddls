@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Gate entry header'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_GATEENTRY_hdr
  as select from ztgate_hdr
  association [0..1] to ZC_IMAGE_VIEWi as _Image on _Image.Text = 'GATE'
  association [0..1] to I_Plant      as _Plant on $projection.Plant = _Plant.Plant
{
  key zid,
      zgate       as Zgate,
      plant       as Plant,
      ebeln,
      gateindt    as Gateindt,
      gateinout   as Gateinout,
      gateoutdt   as Gateoutdt,
      gateoutout  as Gateoutout,
      vehno       as Vehno,
      oname       as Oname,
      drvlicen    as Drvlicen,
      remark      as Remark,
      bill        as Bill,
      tare        as Tare,
      gross       as Gross,
      net         as Net,
      pack        as pack,
      chk         as Chk,
      mblnr       as mblnr,
      gjahr       as gjahr,
      bukrs       as bukrs,
      trans,
      base64,
      created_by,
      party,
      vehicletype,
      netwtbypass,
      container,
      case when gateoutdt is initial then 'X'
           else ' '
      end         as IsGateOutHidden,
      _Image,
      _Plant
}
