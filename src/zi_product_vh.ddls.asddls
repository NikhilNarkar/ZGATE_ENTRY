@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Material Value Help'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType: { serviceQuality: #X, sizeCategory: #M, dataClass: #MIXED }

@Search.searchable: true

define view entity ZI_PRODUCT_VH
  as select from I_Product as Mat
    inner join I_ProductDescription as Desc
      on  Desc.Product  = Mat.Product
      and Desc.Language = $session.system_language
{
  @Search.defaultSearchElement: true
  @Search.fuzzinessThreshold: 0.8
  key Mat.Product                    as Material,

  @Search.defaultSearchElement: true
  @Search.fuzzinessThreshold: 0.8
      Desc.ProductDescription        as MaterialDescription,

      Mat.ProductType                as MaterialType,
      Mat.BaseUnit                   as BaseUnit
}
