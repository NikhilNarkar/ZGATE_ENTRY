//@AccessControl.authorizationCheck: #NOT_REQUIRED
//@EndUserText.label: 'Sales Order Value Help'
//@Metadata.ignorePropagatedAnnotations: true
//@ObjectModel.usageType: { serviceQuality: #X, sizeCategory: #S, dataClass: #MIXED }
//@Search.searchable: true
//define view entity ZI_SALESORDVH
//  as select from I_SalesOrder
//{
//      @Search.defaultSearchElement: true
//  key SalesOrder,
//      @Search.defaultSearchElement: true
//      SoldToParty,
//      SalesOrderType,
//      CreationDate
//}


@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Billing Document Value Help'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType: { serviceQuality: #X, sizeCategory: #S, dataClass: #MIXED }
@Search.searchable: true
define view entity ZI_SALESORDVH
  as select from I_BillingDocument
{
      @Search.defaultSearchElement: true
  key BillingDocument,
      @Search.defaultSearchElement: true
      SoldToParty,
      BillingDocumentType,
      BillingDocumentDate
}
where BillingDocumentType = 'L2'
