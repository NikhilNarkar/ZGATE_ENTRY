*CLASS zcl_nr_parallel DEFINITION
*  PUBLIC
*  FINAL
*  CREATE PUBLIC.
*
*  PUBLIC SECTION.
*    INTERFACES if_abap_parallel.
*
*    METHODS constructor
*      IMPORTING iv_object TYPE VBELN
*                iv_range  TYPE vbeln DEFAULT '01'.
*
*    DATA mv_number TYPE c LENGTH 10 READ-ONLY.
*    DATA mv_error  TYPE string      READ-ONLY.
*
*  PRIVATE SECTION.
*    DATA mv_object TYPE char10.
*    DATA mv_range  TYPE char2.
*ENDCLASS.
*
*CLASS zcl_nr_parallel IMPLEMENTATION.
*
*  METHOD constructor.
*    mv_object = iv_object.
*    mv_range  = iv_range.
*  ENDMETHOD.
*
*  METHOD if_abap_parallel~do.
*    TRY.
*        cl_numberrange_runtime=>number_get(
*          EXPORTING
*            nr_range_nr = mv_range
*            object      = mv_object
*            quantity    = 1
*          IMPORTING
*            number      = DATA(lv_number) ).
*
*        DATA(lv_str) = condense( CONV string( lv_number ) ).
*        IF strlen( lv_str ) > 10.
*          lv_str = substring( val = lv_str off = strlen( lv_str ) - 10 ).
*        ENDIF.
*        mv_number = |{ lv_str ALPHA = IN WIDTH = 10 }|.
*
*      CATCH cx_number_ranges INTO DATA(lx_nr).
*        mv_error = lx_nr->get_text( ).
*    ENDTRY.
*  ENDMETHOD.
*
*ENDCLASS.

CLASS zcl_nr_parallel DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_abap_parallel.

    METHODS constructor
      IMPORTING iv_object TYPE cl_numberrange_runtime=>nr_object
                iv_range  TYPE cl_numberrange_runtime=>nr_interval DEFAULT '01'.

    DATA mv_number TYPE c LENGTH 10 READ-ONLY.
    DATA mv_error  TYPE string      READ-ONLY.

  PRIVATE SECTION.
    DATA mv_object TYPE cl_numberrange_runtime=>nr_object.
    DATA mv_range  TYPE cl_numberrange_runtime=>nr_interval.
ENDCLASS.

CLASS zcl_nr_parallel IMPLEMENTATION.

  METHOD constructor.
    mv_object = iv_object.
    mv_range  = iv_range.
  ENDMETHOD.

  METHOD if_abap_parallel~do.
    TRY.
        cl_numberrange_runtime=>number_get(
          EXPORTING
            nr_range_nr = mv_range
            object      = mv_object
            quantity    = 1
          IMPORTING
            number      = DATA(lv_number) ).

        DATA(lv_str) = condense( CONV string( lv_number ) ).
        IF strlen( lv_str ) > 10.
          lv_str = substring( val = lv_str off = strlen( lv_str ) - 10 ).
        ENDIF.
        mv_number = |{ lv_str ALPHA = IN WIDTH = 10 }|.

      CATCH cx_number_ranges INTO DATA(lx_nr).
        mv_error = lx_nr->get_text( ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
