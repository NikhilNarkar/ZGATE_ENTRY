@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType: { serviceQuality: #X, sizeCategory: #S, dataClass: #MIXED }
@Search.searchable: true
define view entity ZI_PURORDVH as select from I_PurchaseOrderAPI01
{
@Search.defaultSearchElement: true
    key PurchaseOrder
}
