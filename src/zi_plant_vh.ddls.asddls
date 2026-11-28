@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Plant Value Help'
@Search.searchable: true
define view entity ZI_PLANT_VH
  as select from I_Plant
{
      @Search.defaultSearchElement: true
      @Search.ranking: #HIGH
  key Plant,

      @Search.defaultSearchElement: true
      PlantName
}
