@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Billing Document Value Help (JSN)'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType: { serviceQuality: #X, sizeCategory: #S, dataClass: #MIXED }
@Search.searchable: true
define view entity ZI_BILLDOC_GE_VH
  as select from I_BillingDocument
{
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Billing Document'
  key BillingDocument,
      @EndUserText.label: 'Billing Type'
      BillingDocumentType,
      @EndUserText.label: 'Billing Date'
      BillingDocumentDate,
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Customer'
      SoldToParty
}
where BillingDocumentType = 'JSN'
