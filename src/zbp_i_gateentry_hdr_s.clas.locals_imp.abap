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
    " When Sales Order (type OR) is entered/changed -> Customer = sold-to party name
    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        FIELDS ( vbeln trans )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_data).

    CHECK lt_data IS NOT INITIAL.

    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
          lv_salesorder TYPE i_salesorder-salesorder,
          lv_custname   TYPE i_customer-customername.

    LOOP AT lt_data INTO DATA(ls_data).
      CLEAR: lv_salesorder, lv_custname.

      IF ls_data-vbeln IS NOT INITIAL.
        lv_salesorder = |{ ls_data-vbeln ALPHA = IN }|.

        SELECT SINGLE c~customername
          FROM i_salesorder AS so
          INNER JOIN i_customer AS c ON c~customer = so~soldtoparty
          WHERE so~salesorder = @lv_salesorder
          INTO @lv_custname.
      ENDIF.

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
    " Stamp Gate Out Date + Time on every save (create and edit)
    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        FIELDS ( zid )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    CHECK lt_headers IS NOT INITIAL.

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
      update_line-%tky                = ls_header-%tky.
      update_line-gateoutdt           = lv_date.
      update_line-%control-gateoutdt  = if_abap_behv=>mk-on.
      update_line-gateoutout          = lv_time.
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

    READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
      ENTITY zi_gateentry_hdr_s
        FIELDS ( zgate )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    result = VALUE #( FOR ls_header IN lt_headers (
        %tky            = ls_header-%tky
        %action-fetcht1 = if_abap_behv=>fc-o-enabled
      ) ).
  ENDMETHOD.

  METHOD fetcht1.
    " Gate OUT (loading) flow:
    "   NEW entry  (Zgate initial)     -> empty truck  -> fill TARE
    "   EDIT entry (Zgate not initial) -> loaded truck -> fill GROSS, Net = Gross - Tare
    DATA: lv_xml_result_str TYPE string,
          lv_doc_status     TYPE string,
          lv_weight_str     TYPE string,
          lv_prefix         TYPE string,
          lt_update         TYPE TABLE FOR UPDATE zi_gateentry_hdr_s,
          ls_update         TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr_s.

    TRY.
        DATA(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
                                 comm_scenario = 'ZCS_FETCHWEIGHT'
                                 service_id    = 'ZFETCHWEIGHT_REST' ).

        DATA(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination(
                                 i_destination = lo_destination ).

        DATA(lo_request) = lo_http_client->get_http_request( ).
        lo_request->set_header_field(
          i_name  = 'Accept'
          i_value = 'application/json' ).

        DATA(lo_response) = lo_http_client->execute( i_method = if_web_http_client=>get ).
        lv_xml_result_str = lo_response->get_text( ).
        lo_http_client->close( ).

        SPLIT lv_xml_result_str AT '"weight_kg":' INTO lv_prefix lv_doc_status.

        IF sy-subrc = 0 AND lv_doc_status IS NOT INITIAL.
          SPLIT lv_doc_status AT ',' INTO lv_weight_str DATA(lv_rest).
          " Keep only digits and decimal point
          REPLACE ALL OCCURRENCES OF PCRE '[^0-9.]' IN lv_weight_str WITH ''.
          CONDENSE lv_weight_str NO-GAPS.

          IF lv_weight_str IS NOT INITIAL.
            READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
              ENTITY zi_gateentry_hdr_s
                FIELDS ( zgate gross tare net )
                WITH CORRESPONDING #( keys )
              RESULT DATA(lt_hdr).

            LOOP AT lt_hdr INTO DATA(ls_hdr).
              CLEAR ls_update.
              ls_update-%tky = ls_hdr-%tky.

              IF ls_hdr-zgate IS INITIAL.
                " New Gate Out Entry -> empty vehicle -> auto-fill Tare Weight
                ls_update-tare          = lv_weight_str.
                ls_update-%control-tare = if_abap_behv=>mk-on.
              ELSE.
                " Edit Gate Out Entry -> loaded vehicle -> auto-fill Gross & Net Weight
                ls_update-gross          = lv_weight_str.
                ls_update-%control-gross = if_abap_behv=>mk-on.
                ls_update-net            = ls_update-gross - ls_hdr-tare.
                ls_update-%control-net   = if_abap_behv=>mk-on.
              ENDIF.

              APPEND ls_update TO lt_update.
            ENDLOOP.

            IF lt_update IS NOT INITIAL.
              MODIFY ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
                ENTITY zi_gateentry_hdr_s
                  UPDATE FROM lt_update
                REPORTED DATA(lt_mod_reported)
                FAILED DATA(lt_mod_failed).
            ENDIF.

            " Re-read updated values so the Fiori UI refreshes immediately
            READ ENTITIES OF zi_gateentry_hdr_s IN LOCAL MODE
              ENTITY zi_gateentry_hdr_s
                ALL FIELDS WITH CORRESPONDING #( keys )
              RESULT DATA(lt_hdr_updated).

            result = VALUE #( FOR ls_upd IN lt_hdr_updated
                              ( %tky   = ls_upd-%tky
                                %param = CORRESPONDING #( ls_upd ) ) ).

            APPEND VALUE #(
              %msg = new_message_with_text(
                       severity = if_abap_behv_message=>severity-success
                       text     = |Weight fetched: { lv_weight_str } kg| )
            ) TO reported-zi_gateentry_hdr_s.
          ENDIF.
        ELSE.
          LOOP AT keys INTO DATA(ls_key_parse).
            APPEND VALUE #( %tky = ls_key_parse-%tky ) TO failed-zi_gateentry_hdr_s.
            APPEND VALUE #(
              %tky = ls_key_parse-%tky
              %msg = new_message_with_text(
                       severity = if_abap_behv_message=>severity-error
                       text     = |Invalid weighbridge response: { lv_xml_result_str }| )
            ) TO reported-zi_gateentry_hdr_s.
          ENDLOOP.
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

      CATCH cx_sy_conversion_no_number INTO DATA(lx_conv).
        LOOP AT keys INTO DATA(ls_key_conv).
          APPEND VALUE #( %tky = ls_key_conv-%tky ) TO failed-zi_gateentry_hdr_s.
          APPEND VALUE #(
            %tky = ls_key_conv-%tky
            %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                          text     = |Weight conversion error: { lx_conv->get_text( ) }| )
          ) TO reported-zi_gateentry_hdr_s.
        ENDLOOP.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.

