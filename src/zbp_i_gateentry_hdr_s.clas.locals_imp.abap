*CLASS lhc_zi_gateentry_hdr_s DEFINITION INHERITING FROM cl_abap_behavior_handler.
*  PRIVATE SECTION.
*
*    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
*      IMPORTING keys REQUEST requested_authorizations FOR zi_gateentry_hdr_s RESULT result.
*
*    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
*      IMPORTING REQUEST requested_authorizations FOR zi_gateentry_hdr_s RESULT result.
*
*    METHODS ref FOR MODIFY
*      IMPORTING keys FOR ACTION zi_gateentry_hdr_s~ref RESULT result.
*
*    METHODS setdefaults FOR DETERMINE ON SAVE
*      IMPORTING keys FOR zi_gateentry_hdr_s~setdefaults.
*
*    METHODS setgateindatetime1 FOR DETERMINE ON MODIFY
*      IMPORTING keys FOR zi_gateentry_hdr_s~setgateindatetime1.
*
*       METHODS setgateoutdatetime FOR DETERMINE ON SAVE
*      IMPORTING keys FOR zi_gateentry_hdr_s~setgateoutdatetime.
*
*      METHODS calculatenetweight FOR DETERMINE ON MODIFY
*  IMPORTING keys FOR zi_gateentry_hdr_s~calculatenetweight.
*
**    METHODS setClockOut FOR DETERMINE ON MODIFY
**      IMPORTING keys FOR zi_gateentry_hdr_s~setClockOut.
*
*    METHODS get_instance_features FOR INSTANCE FEATURES
*      IMPORTING keys REQUEST requested_features FOR zi_gateentry_hdr_s RESULT result.
*
*    METHODS fetcht1 FOR MODIFY
*      IMPORTING keys FOR ACTION zi_gateentry_hdr_s~fetcht1 RESULT result.
*
*ENDCLASS.
*
*CLASS lhc_zi_gateentry_hdr_s IMPLEMENTATION.
*
*  METHOD get_instance_authorizations.
*  ENDMETHOD.
*
*  METHOD get_global_authorizations.
*
*    IF requested_authorizations-%create EQ if_abap_behv=>mk-on.
*      IF result IS INITIAL.
*        result-%create = if_abap_behv=>auth-allowed.
*      ENDIF.
*    ENDIF.
*
*  ENDMETHOD.
*
*  METHOD calculatenetweight.
*    " Read Gross and Tare fields from the transactional buffer
*    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_s
*        FIELDS ( gross tare net )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
*          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s.
*
*    LOOP AT lt_headers INTO DATA(ls_header).
*      CLEAR update_line.
*      update_line-%tky = ls_header-%tky.
*
*      " Calculate Net = Gross - Tare
*      update_line-net = ls_header-gross - ls_header-tare.
*
*      " Mark the 'net' field for update in RAP
*      update_line-%control-net = if_abap_behv=>mk-on.
*
*      APPEND update_line TO update_lines.
*    ENDLOOP.
*
*    " Apply calculated Net weight back to the entities
*    IF update_lines IS NOT INITIAL.
*      MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*        ENTITY zi_gateentry_hdr_s
*          UPDATE FROM update_lines
*        REPORTED DATA(lt_reported)
*        FAILED DATA(lt_failed).
*    ENDIF.
*  ENDMETHOD.
*
*  METHOD ref.
*
*    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_s
*        ALL FIELDS
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_s
*        ALL FIELDS
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(result_read).
*
*    result = VALUE #(
*      FOR result_order IN result_read
*      (
*        %tky   = result_order-%tky
*        %param = result_order
*      )
*    ).
*
*  ENDMETHOD.
*
*  METHOD setdefaults.
*
*    DATA: nr_number     TYPE cl_numberrange_runtime=>nr_number.
*    DATA: lv_quantity   TYPE i VALUE 1.
*    DATA: lt_poparallel TYPE cl_abap_parallel=>t_in_inst_tab.
*
*    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_s
*        ALL FIELDS
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_data).
*
*    READ TABLE lt_data INTO DATA(w_data) INDEX 1.
*    IF sy-subrc = 0 AND w_data-zgate IS INITIAL.
*
*      DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).
*
*      INSERT NEW zout_parallel( lt_po_details = CORRESPONDING #( lt_data ) )
*        INTO TABLE lt_poparallel.
*
*      IF lt_poparallel IS NOT INITIAL.
*
*        lo_proc->run_inst(
*          EXPORTING
*            p_in_tab = lt_poparallel
*            p_debug  = abap_false
*          IMPORTING
*            p_out_tab = DATA(lt_finished)
*        ).
*
*        READ TABLE lt_finished INTO DATA(ls_finished) INDEX 1.
*        IF sy-subrc = 0.
*          DATA(lo_instance)  = CAST zout_parallel( ls_finished-inst ).
*          DATA(lt_generated) = lo_instance->it_po_final.
*
*          READ TABLE lt_generated INTO DATA(w_g) INDEX 1.
*          IF sy-subrc = 0.
*
*            DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
*                  update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s.
*
*            LOOP AT keys INTO DATA(key).
*              IF line_exists( lt_data[ zid = key-zid ] ).
*                CLEAR update_line.
*                update_line-%tky  = key-%tky.
*                update_line-zgate = w_g-zgate.
*                APPEND update_line TO update_lines.
*              ENDIF.
*            ENDLOOP.
*
*            IF update_lines IS NOT INITIAL.
*              MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*                ENTITY zi_gateentry_hdr_s
*                  UPDATE
*                    FIELDS ( zgate )
*                    WITH update_lines
*                    REPORTED DATA(reported1)
*                    FAILED DATA(failed1)
*                    MAPPED DATA(mapped1).
*            ENDIF.
*
*          ENDIF.
*        ENDIF.
*      ENDIF.
*    ENDIF.
*
*  ENDMETHOD.
*
*  METHOD setgateindatetime1.
*
*    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_s
*        FIELDS ( gateindt gateinout )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
*          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s,
*          lv_date      TYPE d,
*          lv_time      TYPE t.
*
*    TRY.
*        CONVERT UTCLONG utclong_current( )
*          INTO DATE lv_date
*               TIME lv_time
*               TIME ZONE 'INDIA'.
*      CATCH cx_sy_conversion_no_date_time.
*        lv_date = cl_abap_context_info=>get_system_date( ).
*        lv_time = cl_abap_context_info=>get_system_time( ).
*    ENDTRY.
*
*    LOOP AT lt_headers INTO DATA(ls_header).
*      IF ls_header-gateindt IS INITIAL AND ls_header-gateinout IS INITIAL.
*        CLEAR update_line.
*        update_line-%tky      = ls_header-%tky.
*        update_line-gateindt  = lv_date.
*        update_line-gateinout = lv_time.
*        APPEND update_line TO update_lines.
*      ENDIF.
*    ENDLOOP.
*
*    IF update_lines IS NOT INITIAL.
*      MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*        ENTITY zi_gateentry_hdr_s
*          UPDATE
*            FIELDS ( gateindt gateinout )
*            WITH update_lines
*        REPORTED DATA(lt_reported).
*    ENDIF.
*
*  ENDMETHOD.
*
*  METHOD setgateoutdatetime.
*  " Purpose: Stamp Gate Out Date on initial creation, and update Gate Out Time on every save
*  READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*    ENTITY zi_gateentry_hdr_s
*      FIELDS ( gateoutdt gateoutout )
*      WITH CORRESPONDING #( keys )
*    RESULT DATA(lt_headers).
*
*  DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
*        update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s,
*        lv_date      TYPE d,
*        lv_time      TYPE t.
*
*  TRY.
*      CONVERT UTCLONG utclong_current( )
*        INTO DATE lv_date
*             TIME lv_time
*             TIME ZONE 'INDIA'.
*    CATCH cx_sy_conversion_no_date_time.
*      lv_date = cl_abap_context_info=>get_system_date( ).
*      lv_time = cl_abap_context_info=>get_system_time( ).
*  ENDTRY.
*
*  LOOP AT lt_headers INTO DATA(ls_header).
*    CLEAR update_line.
*    update_line-%tky = ls_header-%tky.
*
*    " 1. Set Date ONLY if it is empty (Initial Creation)
*    IF ls_header-gateoutdt IS INITIAL OR ls_header-gateoutdt = '00000000'.
*      update_line-gateoutdt = lv_date.
*      update_line-%control-gateoutdt = if_abap_behv=>mk-on.
*    ENDIF.
*
*    " 2. ALWAYS update Time to current system time on every save (Create & Edit)
*    update_line-gateoutout = lv_time.
*    update_line-%control-gateoutout = if_abap_behv=>mk-on.
*
*    APPEND update_line TO update_lines.
*  ENDLOOP.
*
*  " Apply the modified values back to RAP transactional buffer
*  IF update_lines IS NOT INITIAL.
*    MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_s
*        UPDATE FROM update_lines
*      REPORTED DATA(lt_reported)
*      FAILED DATA(lt_failed).
*  ENDIF.
*
*ENDMETHOD.
*
**  METHOD setClockOut.
**
**    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
**      ENTITY zi_gateentry_hdr_s
**        FIELDS ( gateoutdt gateoutout )
**        WITH CORRESPONDING #( keys )
**      RESULT DATA(lt_headers).
**
**    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
**          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s,
**          lv_date      TYPE d,
**          lv_time      TYPE t.
**
**    TRY.
**        CONVERT UTCLONG utclong_current( )
**          INTO DATE lv_date TIME lv_time TIME ZONE 'INDIA'.
**      CATCH cx_sy_conversion_no_date_time.
**        lv_date = cl_abap_context_info=>get_system_date( ).
**        lv_time = cl_abap_context_info=>get_system_time( ).
**    ENDTRY.
**
**    LOOP AT lt_headers INTO DATA(ls_header).
**      CLEAR update_line.
**      update_line-%tky = ls_header-%tky.
**
**      IF ls_header-gateoutdt IS INITIAL OR ls_header-gateoutdt = '00000000'.
**        update_line-gateoutdt = lv_date.
**        update_line-%control-gateoutdt = if_abap_behv=>mk-on.
**      ENDIF.
**
**      update_line-gateoutout = lv_time.
**      update_line-%control-gateoutout = if_abap_behv=>mk-on.
**
**      APPEND update_line TO update_lines.
**    ENDLOOP.
**
**    IF update_lines IS NOT INITIAL.
**      MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
**        ENTITY zi_gateentry_hdr_s
**          UPDATE FROM update_lines
**        REPORTED DATA(lt_reported).
**    ENDIF.
**
**  ENDMETHOD.
*
*  METHOD get_instance_features.
*
*    DATA: lv_is_authorized TYPE abap_bool VALUE abap_false,
*          lv_uname         TYPE sy-uname.
*
*    TRY.
*        lv_uname = cl_abap_context_info=>get_user_technical_name( ).
*      CATCH cx_abap_context_info_error.
*        lv_uname = sy-uname.
*    ENDTRY.
*
*    SELECT SINGLE @abap_true
*      FROM zuser_id
*      WHERE user_id = @lv_uname
*      INTO @lv_is_authorized.
*
*    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_s
*        FIELDS ( zgate zid gateindt chk chk1 )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*  ENDMETHOD.
*
*  METHOD fetcht1.
*
*    DATA: lv_xml_result_str TYPE string,
*          lv_response       TYPE string,
*          lv_doc_status     TYPE string,
*          lv_error_response TYPE string.
*
*    TRY.
*        DATA(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
*                                 comm_scenario = 'ZCS_FETCHWEIGHT'
*                                 service_id    = 'ZFETCHWEIGHT_REST' ).
*
*        DATA(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination(
*                                 i_destination = lo_destination ).
*
*        DATA(lo_request) = lo_http_client->get_http_request( ).
*        lo_request->set_header_field(
*          i_name  = 'Content-Type'
*          i_value = 'application/json' ).
*
*        DATA(lo_response) = lo_http_client->execute( i_method = if_web_http_client=>get ).
*        lv_xml_result_str = lo_response->get_text( ).
*        lv_response       = lv_xml_result_str.
*
*        DATA: str TYPE string.
*        SPLIT lv_xml_result_str AT '"weight_kg":' INTO str lv_doc_status.
*
*        IF sy-subrc = 0.
*          SPLIT lv_doc_status AT ',' INTO DATA(lv_weight_str) DATA(lv_rest).
*          CONDENSE lv_weight_str.
*
*          READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*            ENTITY zi_gateentry_hdr_s
*              ALL FIELDS
*              WITH CORRESPONDING #( keys )
*            RESULT DATA(lt_hdr).
*
*          result = VALUE #(
*            FOR ls_hdr IN lt_hdr
*            (
*              %tky   = ls_hdr-%tky
*              %param = CORRESPONDING #( ls_hdr )
*            )
*          ).
*        ENDIF.
*
*      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
*        LOOP AT keys INTO DATA(ls_key_dest).
*          APPEND VALUE #( %tky = ls_key_dest-%tky ) TO failed-zi_gateentry_hdr_s.
*          APPEND VALUE #(
*            %tky = ls_key_dest-%tky
*            %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
*                                          text     = lx_dest->get_text( ) )
*          ) TO reported-zi_gateentry_hdr_s.
*        ENDLOOP.
*
*      CATCH cx_web_http_client_error INTO DATA(lx_http).
*        LOOP AT keys INTO DATA(ls_key_http).
*          APPEND VALUE #( %tky = ls_key_http-%tky ) TO failed-zi_gateentry_hdr_s.
*          APPEND VALUE #(
*            %tky = ls_key_http-%tky
*            %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
*                                          text     = lx_http->get_text( ) )
*          ) TO reported-zi_gateentry_hdr_s.
*        ENDLOOP.
*
*    ENDTRY.
*
*  ENDMETHOD.
*
*ENDCLASS.



CLASS lhc_zi_gateentry_hdr_s DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    CONSTANTS gc_plant TYPE c LENGTH 4 VALUE '1002'.   " IEC Mandideep

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zi_gateentry_hdr_s RESULT result.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR zi_gateentry_hdr_s RESULT result.

    METHODS ref FOR MODIFY
      IMPORTING keys FOR ACTION zi_gateentry_hdr_s~ref RESULT result.

    METHODS setplant FOR DETERMINE ON MODIFY
      IMPORTING keys FOR zi_gateentry_hdr_s~setplant.

          METHODS setcustomer FOR DETERMINE ON MODIFY
      IMPORTING keys FOR zi_gateentry_hdr_s~setcustomer.

    METHODS setdefaults FOR DETERMINE ON SAVE
      IMPORTING keys FOR zi_gateentry_hdr_s~setdefaults.

    METHODS setgateindatetime1 FOR DETERMINE ON MODIFY
      IMPORTING keys FOR zi_gateentry_hdr_s~setgateindatetime1.

    METHODS setgateoutdatetime FOR DETERMINE ON SAVE
      IMPORTING keys FOR zi_gateentry_hdr_s~setgateoutdatetime.

    METHODS calculatenetweight FOR DETERMINE ON MODIFY
      IMPORTING keys FOR zi_gateentry_hdr_s~calculatenetweight.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR zi_gateentry_hdr_s RESULT result.

    METHODS fetcht1 FOR MODIFY
      IMPORTING keys FOR ACTION zi_gateentry_hdr_s~fetcht1 RESULT result.
ENDCLASS.

CLASS lhc_zi_gateentry_hdr_s IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD get_global_authorizations.
    IF requested_authorizations-%create EQ if_abap_behv=>mk-on.
      result-%create = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD setplant.
    " Runs when a new entry is opened -> Plant fixed to 1002
    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        FIELDS ( plant )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_data).

    CHECK lt_data IS NOT INITIAL.

    MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        UPDATE FIELDS ( plant )
        WITH VALUE #( FOR ls_data IN lt_data
                      ( %tky  = ls_data-%tky
                        plant = gc_plant ) ).
  ENDMETHOD.

    METHOD setcustomer.
    " When Billing Document is entered/changed -> Customer = BillToName from ZI_DEBIT_NOTE
    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        FIELDS ( vbeln trans )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_data).

    CHECK lt_data IS NOT INITIAL.

    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
          lv_billdoc   TYPE i_billingdocument-billingdocument,
          lv_custname  TYPE zi_debit_note-billtoname.

    LOOP AT lt_data INTO DATA(ls_data).
      CLEAR: lv_billdoc, lv_custname.

      IF ls_data-vbeln IS NOT INITIAL.
        " Add leading zeros in case the number was typed without them
        lv_billdoc = |{ ls_data-vbeln ALPHA = IN }|.

        SELECT SINGLE billtoname
          FROM zi_debit_note
          WHERE billingdocument = @lv_billdoc
          INTO @lv_custname.
      ENDIF.

      " Billing Document cleared or not found -> Customer cleared too
      APPEND VALUE #( %tky           = ls_data-%tky
                      trans          = lv_custname
                      %control-trans = if_abap_behv=>mk-on ) TO update_lines.
    ENDLOOP.

    MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        UPDATE FROM update_lines
      REPORTED DATA(lt_reported)
      FAILED DATA(lt_failed).
  ENDMETHOD.

*  METHOD calculatenetweight.
*    " Net = Tare - Gross, calculated only once Gross is entered (at Edit), else 0.
*    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_s
*        FIELDS ( gross tare net )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
*          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s.
*
*    LOOP AT lt_headers INTO DATA(ls_header).
*      CLEAR update_line.
*      update_line-%tky = ls_header-%tky.
*
*      IF ls_header-gross IS INITIAL.
*        update_line-net = 0.
*      ELSE.
*        update_line-net = ls_header-tare - ls_header-gross.
*      ENDIF.
*
*      update_line-%control-net = if_abap_behv=>mk-on.
*      APPEND update_line TO update_lines.
*    ENDLOOP.
*
*    IF update_lines IS NOT INITIAL.
*      MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
*        ENTITY zi_gateentry_hdr_s
*          UPDATE FROM update_lines
*        REPORTED DATA(lt_reported)
*        FAILED DATA(lt_failed).
*    ENDIF.
*  ENDMETHOD.

METHOD calculatenetweight.
    " Loading: Tare (empty truck) first, Gross (loaded) at Edit.
    " Net = Gross - Tare only once Gross is entered, else 0.
    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        FIELDS ( gross tare net )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s.

    LOOP AT lt_headers INTO DATA(ls_header).
      CLEAR update_line.
      update_line-%tky = ls_header-%tky.

      IF ls_header-gross IS INITIAL.
        update_line-net = 0.
      ELSE.
        update_line-net = ls_header-gross - ls_header-tare.
      ENDIF.

      update_line-%control-net = if_abap_behv=>mk-on.
      APPEND update_line TO update_lines.
    ENDLOOP.

    IF update_lines IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
        ENTITY zi_gateentry_hdr_s
          UPDATE FROM update_lines
        REPORTED DATA(lt_reported)
        FAILED DATA(lt_failed).
    ENDIF.
  ENDMETHOD.

  METHOD ref.
    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        ALL FIELDS
        WITH CORRESPONDING #( keys )
      RESULT DATA(result_read).

    result = VALUE #( FOR result_order IN result_read
                      ( %tky   = result_order-%tky
                        %param = result_order ) ).
  ENDMETHOD.

  METHOD setdefaults.
    " Gate Entry No - drawn only on final Save of a NEW entry
    DATA: lt_poparallel TYPE cl_abap_parallel=>t_in_inst_tab.

    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        ALL FIELDS
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_data).

    READ TABLE lt_data INTO DATA(w_data) INDEX 1.
    IF sy-subrc = 0 AND w_data-zgate IS INITIAL.

      DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).

      INSERT NEW zout_parallel( lt_po_details = CORRESPONDING #( lt_data ) )
        INTO TABLE lt_poparallel.

      IF lt_poparallel IS NOT INITIAL.
        lo_proc->run_inst(
          EXPORTING
            p_in_tab  = lt_poparallel
            p_debug   = abap_false
          IMPORTING
            p_out_tab = DATA(lt_finished) ).

        READ TABLE lt_finished INTO DATA(ls_finished) INDEX 1.
        IF sy-subrc = 0.
          DATA(lo_instance)  = CAST zout_parallel( ls_finished-inst ).
          DATA(lt_generated) = lo_instance->it_po_final.

          READ TABLE lt_generated INTO DATA(w_g) INDEX 1.
          IF sy-subrc = 0.
            DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
                  update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s.

            LOOP AT keys INTO DATA(key).
              IF line_exists( lt_data[ zid = key-zid ] ).
                CLEAR update_line.
                update_line-%tky  = key-%tky.
                update_line-zgate = w_g-zgate.
                APPEND update_line TO update_lines.
              ENDIF.
            ENDLOOP.

            IF update_lines IS NOT INITIAL.
              MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
                ENTITY zi_gateentry_hdr_s
                  UPDATE FIELDS ( zgate )
                  WITH update_lines
                REPORTED DATA(reported1)
                FAILED DATA(failed1).
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD setgateindatetime1.
    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        FIELDS ( gateindt gateinout )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s,
          lv_date      TYPE d,
          lv_time      TYPE t.

    TRY.
        CONVERT UTCLONG utclong_current( )
          INTO DATE lv_date
               TIME lv_time
               TIME ZONE 'INDIA'.
      CATCH cx_sy_conversion_no_date_time.
        lv_date = cl_abap_context_info=>get_system_date( ).
        lv_time = cl_abap_context_info=>get_system_time( ).
    ENDTRY.

    LOOP AT lt_headers INTO DATA(ls_header).
      IF ls_header-gateindt IS INITIAL AND ls_header-gateinout IS INITIAL.
        CLEAR update_line.
        update_line-%tky      = ls_header-%tky.
        update_line-gateindt  = lv_date.
        update_line-gateinout = lv_time.
        APPEND update_line TO update_lines.
      ENDIF.
    ENDLOOP.

    IF update_lines IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
        ENTITY zi_gateentry_hdr_s
          UPDATE FIELDS ( gateindt gateinout )
          WITH update_lines
        REPORTED DATA(lt_reported).
    ENDIF.
  ENDMETHOD.

  METHOD setgateoutdatetime.
    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        FIELDS ( gateoutdt gateoutout )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s,
          lv_date      TYPE d,
          lv_time      TYPE t.

    TRY.
        CONVERT UTCLONG utclong_current( )
          INTO DATE lv_date
               TIME lv_time
               TIME ZONE 'INDIA'.
      CATCH cx_sy_conversion_no_date_time.
        lv_date = cl_abap_context_info=>get_system_date( ).
        lv_time = cl_abap_context_info=>get_system_time( ).
    ENDTRY.

    LOOP AT lt_headers INTO DATA(ls_header).
      CLEAR update_line.
      update_line-%tky = ls_header-%tky.

      IF ls_header-gateoutdt IS INITIAL OR ls_header-gateoutdt = '00000000'.
        update_line-gateoutdt = lv_date.
        update_line-%control-gateoutdt = if_abap_behv=>mk-on.
      ENDIF.

      update_line-gateoutout = lv_time.
      update_line-%control-gateoutout = if_abap_behv=>mk-on.

      APPEND update_line TO update_lines.
    ENDLOOP.

    IF update_lines IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
        ENTITY zi_gateentry_hdr_s
          UPDATE FROM update_lines
        REPORTED DATA(lt_reported)
        FAILED DATA(lt_failed).
    ENDIF.
  ENDMETHOD.

  METHOD get_instance_features.
    " Zgate is assigned only on Save, so:
    "   Zgate initial     -> NEW entry  (empty truck)  -> Tare editable,  Gross read-only
    "   Zgate not initial -> EDIT entry (loaded truck) -> Gross editable, Tare read-only
    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        FIELDS ( zgate )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    result = VALUE #( FOR ls_header IN lt_headers (
        %tky            = ls_header-%tky
        %action-fetcht1 = if_abap_behv=>fc-o-enabled
        %field-tare     = COND #( WHEN ls_header-zgate IS INITIAL
                                  THEN if_abap_behv=>fc-f-unrestricted
                                  ELSE if_abap_behv=>fc-f-read_only )
        %field-gross    = COND #( WHEN ls_header-zgate IS INITIAL
                                  THEN if_abap_behv=>fc-f-read_only
                                  ELSE if_abap_behv=>fc-f-unrestricted )
      ) ).
  ENDMETHOD.

  METHOD fetcht1.
    DATA: lv_xml_result_str TYPE string,
          lv_response       TYPE string,
          lv_doc_status     TYPE string,
          lv_error_response TYPE string.

    TRY.
        DATA(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
                                 comm_scenario = 'ZCS_FETCHWEIGHT'
                                 service_id    = 'ZFETCHWEIGHT_REST' ).

        DATA(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination(
                                 i_destination = lo_destination ).

        DATA(lo_request) = lo_http_client->get_http_request( ).
        lo_request->set_header_field(
          i_name  = 'Content-Type'
          i_value = 'application/json' ).

        DATA(lo_response) = lo_http_client->execute( i_method = if_web_http_client=>get ).
        lv_xml_result_str = lo_response->get_text( ).
        lv_response       = lv_xml_result_str.

        DATA: str TYPE string.
        SPLIT lv_xml_result_str AT '"weight_kg":' INTO str lv_doc_status.

        IF sy-subrc = 0.
          SPLIT lv_doc_status AT ',' INTO DATA(lv_weight_str) DATA(lv_rest).
          CONDENSE lv_weight_str.

          READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
            ENTITY zi_gateentry_hdr_s
              ALL FIELDS
              WITH CORRESPONDING #( keys )
            RESULT DATA(lt_hdr).

          result = VALUE #( FOR ls_hdr IN lt_hdr
                            ( %tky   = ls_hdr-%tky
                              %param = CORRESPONDING #( ls_hdr ) ) ).
        ENDIF.

      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
        LOOP AT keys INTO DATA(ls_key_dest).
          APPEND VALUE #( %tky = ls_key_dest-%tky ) TO failed-zi_gateentry_hdr_s.
          APPEND VALUE #(
            %tky = ls_key_dest-%tky
            %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                          text     = lx_dest->get_text( ) )
          ) TO reported-zi_gateentry_hdr_s.
        ENDLOOP.

      CATCH cx_web_http_client_error INTO DATA(lx_http).
        LOOP AT keys INTO DATA(ls_key_http).
          APPEND VALUE #( %tky = ls_key_http-%tky ) TO failed-zi_gateentry_hdr_s.
          APPEND VALUE #(
            %tky = ls_key_http-%tky
            %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                          text     = lx_http->get_text( ) )
          ) TO reported-zi_gateentry_hdr_s.
        ENDLOOP.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
