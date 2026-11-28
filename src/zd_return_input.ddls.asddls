@EndUserText.label: 'Return Details'
define abstract entity ZD_RETURN_INPUT
{
  @EndUserText.label: 'Return Quantity'
  ReturnQty  : abap.dec(13,3); 

  @EndUserText.label: 'Return Date'
  ReturnDate : abap.dats;
}
