@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Sales Order Value Help (type OR)'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType: { serviceQuality: #X, sizeCategory: #S, dataClass: #MIXED }
@ObjectModel.dataCategory: #VALUE_HELP
@Search.searchable: true
define view entity ZI_SALESORDVH
  as select from    I_SalesOrder as so
    left outer join I_Customer   as cust on cust.Customer = so.SoldToParty
{
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @EndUserText.label: 'Sales Order'
  key so.SalesOrder,
      @EndUserText.label: 'Order Type'
      so.SalesOrderType,
      @EndUserText.label: 'Order Date'
      so.SalesOrderDate,
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Sold-to Party'
      so.SoldToParty,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @EndUserText.label: 'Customer Name'
      cust.CustomerName,
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Customer PO No'
      so.PurchaseOrderByCustomer
}
// "OR" is stored internally as "TA" (SAP converts it on screen) - both are covered
where so.SalesOrderType = 'TA'
   or so.SalesOrderType = 'OR'
