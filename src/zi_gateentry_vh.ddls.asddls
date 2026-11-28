//@AccessControl.authorizationCheck: #NOT_REQUIRED
//@EndUserText.label: 'Gate Entry Value Help'
//@Search.searchable: true
//define view entity ZI_GATEENTRY_VH
//  as select from    ztgate_hdr_s as s
//    left outer join ztgate_hdr_r as r on r.zgate = s.zgate
//{
//      @Search.defaultSearchElement: true
//      @EndUserText.label: 'Gate Entry No'
//  key s.zgate      as Zgate,
//      @EndUserText.label: 'Plant'
//      s.plant      as Plant,
//      @EndUserText.label: 'Vehicle No'
//      s.vehno      as Vehno,
//      @EndUserText.label: 'Driver Name'
//      s.oname      as Oname,
//      @EndUserText.label: 'Driver License No'
//      s.drvlicen   as Drvlicen,
//      @EndUserText.label: 'Gate In Date'
//      s.gateindt   as Gateindt,
//      @EndUserText.label: 'Gate In Time'
//      s.gateinout  as Gateinout,
//      @EndUserText.label: 'Gate Out Date'
//      s.gateoutdt  as Gateoutdt,
//      @EndUserText.label: 'Gate Out Time'
//      s.gateoutout as Gateoutout
//}
//where s.zgate <> ''
//  and r.zid   is null


@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Gate Entry Value Help'
@Search.searchable: true
define view entity ZI_GATEENTRY_VH
  as select from    ztgate_reg   as s
    left outer join ztgate_hdr_r as r on r.zgate = s.zgate
{
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Gate Entry No'
  key s.zgate      as Zgate,
      @EndUserText.label: 'Plant'
      s.plant      as Plant,
      @EndUserText.label: 'Vehicle No'
      s.vehno      as Vehno,
      @EndUserText.label: 'Driver Name'
      s.oname      as Oname,
      @EndUserText.label: 'Driver License No'
      s.drvlicen   as Drvlicen,
      @EndUserText.label: 'Gate In Date'
      s.gateindt   as Gateindt,
      @EndUserText.label: 'Gate In Time'
      s.gateinout  as Gateinout,
      @EndUserText.label: 'Gate Out Date'
      s.gateoutdt  as Gateoutdt,
      @EndUserText.label: 'Gate Out Time'
      s.gateoutout as Gateoutout
}
where s.zgate <> ''
  and r.zid   is null
