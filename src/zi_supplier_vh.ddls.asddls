@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Supplier Value Help'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType: { serviceQuality: #X, sizeCategory: #S, dataClass: #MIXED }
@Search.searchable: true
define view entity ZI_SUPPLIER_VH
  as select from I_Supplier
{
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Supplier'
      @ObjectModel.text.element: ['SupplierName']
  key Supplier,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @Semantics.text: true
      @EndUserText.label: 'Supplier Name'
      SupplierName,
      @EndUserText.label: 'City'
      CityName
}
