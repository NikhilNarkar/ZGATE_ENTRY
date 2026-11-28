*CLASS lsc_zi_gateentry_hdr DEFINITION INHERITING FROM cl_abap_behavior_saver.
*  PROTECTED SECTION.
*ENDCLASS.
*
*CLASS lhc_zi_gateentry_hdr DEFINITION INHERITING FROM cl_abap_behavior_handler.
*  PRIVATE SECTION.
*    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
*      IMPORTING keys REQUEST requested_authorizations FOR hdr RESULT result.
*
*    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
*      IMPORTING REQUEST requested_authorizations FOR hdr RESULT result.
*
*    METHODS creategrn FOR MODIFY
*      IMPORTING keys FOR ACTION hdr~creategrn RESULT result.
*
*    METHODS setdefaults FOR DETERMINE ON MODIFY
*      IMPORTING keys FOR hdr~setdefaults.
*
*    METHODS ref FOR MODIFY
*      IMPORTING keys FOR ACTION hdr~ref RESULT result.
*
*    METHODS setgateindatetime FOR DETERMINE ON MODIFY
*      IMPORTING keys FOR hdr~setgateindatetime.
*
*    METHODS setgateoutdatetime FOR DETERMINE ON SAVE
*      IMPORTING keys FOR hdr~setgateoutdatetime.
*
*      METHODS calculatenetweight FOR DETERMINE ON MODIFY
*  IMPORTING keys FOR hdr~calculatenetweight.
*
*    METHODS get_instance_features FOR INSTANCE FEATURES
*      IMPORTING keys REQUEST requested_features FOR hdr RESULT result.
*
*    METHODS fetcht FOR MODIFY
*      IMPORTING keys FOR ACTION hdr~fetcht RESULT result.
*ENDCLASS.
*
*CLASS lsc_zi_gateentry_hdr IMPLEMENTATION.
*ENDCLASS.
*
*CLASS lhc_zi_gateentry_hdr IMPLEMENTATION.
*
*  METHOD get_instance_authorizations.
*    LOOP AT keys INTO DATA(ls_key).
*      INSERT VALUE #(
*          %tky = ls_key-%tky
*          %action-creategrn = if_abap_behv=>auth-allowed
*          %update           = if_abap_behv=>auth-allowed
*          %delete           = if_abap_behv=>auth-allowed
*        ) INTO TABLE result.
*    ENDLOOP.
*  ENDMETHOD.
*
*  METHOD get_global_authorizations.
*    IF requested_authorizations-%create EQ if_abap_behv=>mk-on.
*      result-%create = if_abap_behv=>auth-allowed.
*    ENDIF.
*  ENDMETHOD.
*
*  METHOD creategrn.
*
*    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*      ENTITY hdr
*        FIELDS ( plant )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*    IF lt_headers IS INITIAL.
*      RETURN.
*    ENDIF.
*
*    DATA(ls_header) = lt_headers[ 1 ].
*
*    DATA: lt_poparallel TYPE cl_abap_parallel=>t_in_inst_tab.
*    DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).
*
*    INSERT NEW zbp_gate_boparallel(
*      lt_po_details  = CORRESPONDING #( lt_headers )
*      lt_po_details1 = VALUE #( )
*      lt_po          = VALUE #( )
*    ) INTO TABLE lt_poparallel.
*
*    IF lt_poparallel IS NOT INITIAL.
*      lo_proc->run_inst(
*        EXPORTING
*          p_in_tab = lt_poparallel
*          p_debug  = abap_false
*        IMPORTING
*          p_out_tab = DATA(lt_finished1) ).
*
*      DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
*            update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr.
*
*      DATA: lv_first_mblnr TYPE string,
*            lv_first_gjahr TYPE string.
*
*      LOOP AT lt_finished1 INTO DATA(ls_finished).
*        DATA(lo_instance)  = CAST zbp_gate_boparallel( ls_finished-inst ).
*        DATA(lt_generated) = lo_instance->it_po_final.
*
*        READ TABLE lt_generated INTO DATA(w_g) INDEX 1.
*        IF sy-subrc = 0.
*          IF w_g-mblnr IS NOT INITIAL.
*            IF lv_first_mblnr IS INITIAL.
*              lv_first_mblnr = w_g-mblnr.
*              lv_first_gjahr = w_g-gjahr.
*            ENDIF.
*
*            APPEND VALUE #(
*              %msg = new_message_with_text(
*                       severity = if_abap_behv_message=>severity-success
*                       text     = |{ w_g-mblnr } created successfully.| )
*            ) TO reported-hdr.
*          ELSE.
*            SELECT SINGLE mess
*              FROM ztgate_in_log
*              WHERE zgate = @w_g-zgate
*              INTO @DATA(w_r1).
*
*            APPEND VALUE #(
*              %msg = new_message_with_text(
*                       severity = if_abap_behv_message=>severity-error
*                       text     = |Error : { w_r1 }| )
*            ) TO reported-hdr.
*          ENDIF.
*        ENDIF.
*      ENDLOOP.
*
*      IF lv_first_mblnr IS NOT INITIAL.
*        LOOP AT keys INTO DATA(key).
*          IF line_exists( lt_headers[ zid = key-zid ] ).
*            CLEAR update_line.
*            update_line-%tky  = key-%tky.
*            update_line-mblnr = lv_first_mblnr.
*            update_line-gjahr = lv_first_gjahr.
*            APPEND update_line TO update_lines.
*          ENDIF.
*        ENDLOOP.
*
*        IF update_lines IS NOT INITIAL.
*          MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*            ENTITY hdr
*              UPDATE FIELDS ( mblnr gjahr )
*              WITH update_lines.
*        ENDIF.
*      ENDIF.
*    ENDIF.
*
*    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*      ENTITY hdr
*        ALL FIELDS WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_result_hdr).
*
*    result = VALUE #( FOR result_hdr IN lt_result_hdr
*                      ( %tky   = result_hdr-%tky
*                        %param = result_hdr ) ).
*
*  ENDMETHOD.
*
*  METHOD calculatenetweight.
*    " Read Gross and Tare fields from the transactional buffer
*    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*      ENTITY hdr
*        FIELDS ( gross tare net )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
*          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr.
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
*      MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*        ENTITY hdr
*          UPDATE FROM update_lines
*        REPORTED DATA(lt_reported)
*        FAILED DATA(lt_failed).
*    ENDIF.
*  ENDMETHOD.
*
*  METHOD setdefaults.
*
*    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*      ENTITY hdr
*        ALL FIELDS
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_data).
*
*    READ TABLE lt_data INTO DATA(w_data) INDEX 1.
*    IF w_data-zgate IS INITIAL.
*      DATA: lt_poparallel TYPE cl_abap_parallel=>t_in_inst_tab.
*      DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).
*
*      INSERT NEW zbp_parallel(
*        lt_po_details = CORRESPONDING #( lt_data )
*      ) INTO TABLE lt_poparallel.
*
*      IF lt_poparallel IS NOT INITIAL.
*        lo_proc->run_inst(
*          EXPORTING
*            p_in_tab = lt_poparallel
*            p_debug  = abap_false
*          IMPORTING
*            p_out_tab = DATA(lt_finished) ).
*
*        READ TABLE lt_finished INTO DATA(ls_finished) INDEX 1.
*        DATA(lo_instance)  = CAST zbp_parallel( ls_finished-inst ).
*        DATA(lt_generated) = lo_instance->it_po_final.
*
*        READ TABLE lt_generated INTO DATA(w_g) INDEX 1.
*
*        DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
*              update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr.
*
*        LOOP AT keys INTO DATA(key).
*          IF line_exists( lt_data[ zid = key-zid ] ).
*            CLEAR update_line.
*            update_line-%tky  = key-%tky.
*            update_line-zgate = w_g-zgate.
*            APPEND update_line TO update_lines.
*          ENDIF.
*        ENDLOOP.
*
*        MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*          ENTITY hdr
*            UPDATE FIELDS ( zgate )
*            WITH update_lines.
*      ENDIF.
*    ENDIF.
*
*  ENDMETHOD.
*
*  METHOD ref.
*
*    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*      ENTITY hdr
*        ALL FIELDS WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    DATA: lt_update TYPE TABLE FOR UPDATE zi_gateentry_hdr,
*          ls_update TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr,
*          lv_date   TYPE d,
*          lv_time   TYPE t.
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
*      CLEAR ls_update.
*      ls_update-%tky       = ls_header-%tky.
*      ls_update-gateoutdt  = lv_date.
*      ls_update-gateoutout = lv_time.
*      APPEND ls_update TO lt_update.
*    ENDLOOP.
*
*    IF lt_update IS NOT INITIAL.
*      MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*        ENTITY hdr
*          UPDATE FIELDS ( gateoutdt gateoutout )
*          WITH lt_update.
*    ENDIF.
*
*    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*      ENTITY hdr
*        ALL FIELDS WITH CORRESPONDING #( keys )
*      RESULT DATA(result_read).
*
*    result = VALUE #( FOR ls_hdr IN result_read
*                      ( %tky   = ls_hdr-%tky
*                        %param = ls_hdr ) ).
*
*  ENDMETHOD.
*
*  METHOD setgateindatetime.
*
*    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*      ENTITY hdr
*        FIELDS ( gateindt gateinout )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_gate_entries).
*
*    CHECK lt_gate_entries IS NOT INITIAL.
*
*    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
*          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr,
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
*    LOOP AT lt_gate_entries INTO DATA(ls_gate_entry).
*      IF ls_gate_entry-gateindt IS INITIAL AND ls_gate_entry-gateinout IS INITIAL.
*        CLEAR update_line.
*        update_line-%tky      = ls_gate_entry-%tky.
*        update_line-gateindt  = lv_date.
*        update_line-gateinout = lv_time.
*        APPEND update_line TO update_lines.
*      ENDIF.
*    ENDLOOP.
*
*    IF update_lines IS NOT INITIAL.
*      MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*        ENTITY hdr
*          UPDATE FIELDS ( gateindt gateinout )
*          WITH update_lines.
*    ENDIF.
*
*  ENDMETHOD.
*
*METHOD setgateoutdatetime.
*  " Purpose: Stamp Gate Out Date on initial creation, and update Gate Out Time on every save
*  READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*    ENTITY hdr
*      FIELDS ( gateoutdt gateoutout )
*      WITH CORRESPONDING #( keys )
*    RESULT DATA(lt_headers).
*
*  DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
*        update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr,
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
*    MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*      ENTITY hdr
*        UPDATE FROM update_lines
*      REPORTED DATA(lt_reported)
*      FAILED DATA(lt_failed).
*  ENDIF.
*
*ENDMETHOD.
*
*  METHOD get_instance_features.
*
*    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*      ENTITY hdr
*        ALL FIELDS
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    READ TABLE lt_headers INTO DATA(ls_hdr) INDEX 1.
*
*    result = VALUE #( FOR ls_header IN lt_headers (
*        %tky = ls_header-%tky
*        %update = COND #( WHEN ls_hdr-mblnr IS NOT INITIAL
*                          THEN if_abap_behv=>fc-o-disabled
*                          ELSE if_abap_behv=>fc-o-enabled )
*        %action-creategrn = COND #( WHEN ls_hdr-mblnr IS NOT INITIAL
*                                    THEN if_abap_behv=>fc-o-disabled
*                                    ELSE if_abap_behv=>fc-o-enabled )
*        %action-fetcht = COND #( WHEN ls_hdr-mblnr IS NOT INITIAL
*                                 THEN if_abap_behv=>fc-o-disabled
*                                 ELSE if_abap_behv=>fc-o-enabled )
*      )
*    ).
*
*  ENDMETHOD.
*
* METHOD fetcht.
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
*        " Execute HTTP call directly in the main TRY block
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
*          READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
*            ENTITY hdr
*              ALL FIELDS WITH CORRESPONDING #( keys )
*            RESULT DATA(lt_hdr).
*
*          result = VALUE #( FOR ls_hdr IN lt_hdr
*                            ( %tky = ls_hdr-%tky
*                              %param = CORRESPONDING #( ls_hdr ) ) ).
*        ENDIF.
*
*      " =======================================================================
*      " ERROR HANDLING: Clear the ATC warning and send errors to the UI
*      " =======================================================================
*      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
*        LOOP AT keys INTO DATA(ls_key_dest).
*          APPEND VALUE #( %tky = ls_key_dest-%tky ) TO failed-hdr.
*          APPEND VALUE #(
*            %tky = ls_key_dest-%tky
*            %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
*                                          text     = lx_dest->get_text( ) )
*          ) TO reported-hdr.
*        ENDLOOP.
*
*      CATCH cx_web_http_client_error INTO DATA(lx_http).
*        LOOP AT keys INTO DATA(ls_key_http).
*          APPEND VALUE #( %tky = ls_key_http-%tky ) TO failed-hdr.
*          APPEND VALUE #(
*            %tky = ls_key_http-%tky
*            %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
*                                          text     = lx_http->get_text( ) )
*          ) TO reported-hdr.
*        ENDLOOP.
*
*    ENDTRY.
*  ENDMETHOD.
*
*ENDCLASS.


CLASS lsc_zi_gateentry_hdr DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
ENDCLASS.

CLASS lhc_zi_gateentry_hdr DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    CONSTANTS gc_plant TYPE c LENGTH 4 VALUE '1002'.   " IEC Mandideep

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR hdr RESULT result.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR hdr RESULT result.

    METHODS creategrn FOR MODIFY
      IMPORTING keys FOR ACTION hdr~creategrn RESULT result.

    METHODS setdefaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR hdr~setdefaults.

    METHODS setgateno FOR DETERMINE ON SAVE
      IMPORTING keys FOR hdr~setgateno.

          METHODS settransporter FOR DETERMINE ON MODIFY
      IMPORTING keys FOR hdr~settransporter.

    METHODS ref FOR MODIFY
      IMPORTING keys FOR ACTION hdr~ref RESULT result.

    METHODS setgateindatetime FOR DETERMINE ON MODIFY
      IMPORTING keys FOR hdr~setgateindatetime.

    METHODS setgateoutdatetime FOR DETERMINE ON SAVE
      IMPORTING keys FOR hdr~setgateoutdatetime.

    METHODS calculatenetweight FOR DETERMINE ON MODIFY
      IMPORTING keys FOR hdr~calculatenetweight.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR hdr RESULT result.

    METHODS fetcht FOR MODIFY
      IMPORTING keys FOR ACTION hdr~fetcht RESULT result.
ENDCLASS.

CLASS lsc_zi_gateentry_hdr IMPLEMENTATION.
ENDCLASS.

CLASS lhc_zi_gateentry_hdr IMPLEMENTATION.

  METHOD get_instance_authorizations.
    LOOP AT keys INTO DATA(ls_key).
      INSERT VALUE #(
          %tky = ls_key-%tky
          %action-creategrn = if_abap_behv=>auth-allowed
          %update           = if_abap_behv=>auth-allowed
          %delete           = if_abap_behv=>auth-allowed
        ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_global_authorizations.
    IF requested_authorizations-%create EQ if_abap_behv=>mk-on.
      result-%create = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD creategrn.

    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        FIELDS ( plant )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).
    IF lt_headers IS INITIAL.
      RETURN.
    ENDIF.

    DATA(ls_header) = lt_headers[ 1 ].

    DATA: lt_poparallel TYPE cl_abap_parallel=>t_in_inst_tab.
    DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).

    INSERT NEW zbp_gate_boparallel(
      lt_po_details  = CORRESPONDING #( lt_headers )
      lt_po_details1 = VALUE #( )
      lt_po          = VALUE #( )
    ) INTO TABLE lt_poparallel.

    IF lt_poparallel IS NOT INITIAL.
      lo_proc->run_inst(
        EXPORTING
          p_in_tab = lt_poparallel
          p_debug  = abap_false
        IMPORTING
          p_out_tab = DATA(lt_finished1) ).

      DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
            update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr.

      DATA: lv_first_mblnr TYPE string,
            lv_first_gjahr TYPE string.

      LOOP AT lt_finished1 INTO DATA(ls_finished).
        DATA(lo_instance)  = CAST zbp_gate_boparallel( ls_finished-inst ).
        DATA(lt_generated) = lo_instance->it_po_final.

        READ TABLE lt_generated INTO DATA(w_g) INDEX 1.
        IF sy-subrc = 0.
          IF w_g-mblnr IS NOT INITIAL.
            IF lv_first_mblnr IS INITIAL.
              lv_first_mblnr = w_g-mblnr.
              lv_first_gjahr = w_g-gjahr.
            ENDIF.

            APPEND VALUE #(
              %msg = new_message_with_text(
                       severity = if_abap_behv_message=>severity-success
                       text     = |{ w_g-mblnr } created successfully.| )
            ) TO reported-hdr.
          ELSE.
            SELECT SINGLE mess
              FROM ztgate_in_log
              WHERE zgate = @w_g-zgate
              INTO @DATA(w_r1).

            APPEND VALUE #(
              %msg = new_message_with_text(
                       severity = if_abap_behv_message=>severity-error
                       text     = |Error : { w_r1 }| )
            ) TO reported-hdr.
          ENDIF.
        ENDIF.
      ENDLOOP.

      IF lv_first_mblnr IS NOT INITIAL.
        LOOP AT keys INTO DATA(key).
          IF line_exists( lt_headers[ zid = key-zid ] ).
            CLEAR update_line.
            update_line-%tky  = key-%tky.
            update_line-mblnr = lv_first_mblnr.
            update_line-gjahr = lv_first_gjahr.
            APPEND update_line TO update_lines.
          ENDIF.
        ENDLOOP.

        IF update_lines IS NOT INITIAL.
          MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
            ENTITY hdr
              UPDATE FIELDS ( mblnr gjahr )
              WITH update_lines.
        ENDIF.
      ENDIF.
    ENDIF.

    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result_hdr).

    result = VALUE #( FOR result_hdr IN lt_result_hdr
                      ( %tky   = result_hdr-%tky
                        %param = result_hdr ) ).

  ENDMETHOD.

  METHOD calculatenetweight.
    " Net = Gross - Tare, only once Tare has been entered (at Edit time).
    " On the create screen (Tare still empty) Net stays 0.
    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        FIELDS ( gross tare net )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr.

    LOOP AT lt_headers INTO DATA(ls_header).
      CLEAR update_line.
      update_line-%tky = ls_header-%tky.

      IF ls_header-tare IS INITIAL.
        update_line-net = 0.
      ELSE.
        update_line-net = ls_header-gross - ls_header-tare.
      ENDIF.

      update_line-%control-net = if_abap_behv=>mk-on.
      APPEND update_line TO update_lines.
    ENDLOOP.

    IF update_lines IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
        ENTITY hdr
          UPDATE FROM update_lines
        REPORTED DATA(lt_reported)
        FAILED DATA(lt_failed).
    ENDIF.
  ENDMETHOD.

  METHOD setdefaults.
    " Runs when the draft is created (New Object screen).
    " Only fixes the Plant to 1002 - the Gate Entry No is NOT drawn here anymore.
    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        FIELDS ( plant )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_data).

    CHECK lt_data IS NOT INITIAL.

    MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        UPDATE FIELDS ( plant )
        WITH VALUE #( FOR ls_data IN lt_data
                      ( %tky  = ls_data-%tky
                        plant = gc_plant ) ).
  ENDMETHOD.

  METHOD setgateno.
    " Runs ONLY during the final Save (draft activation) of a NEW entry.
    " Discarding / abandoning the draft never consumes a number.
    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        ALL FIELDS
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_data).

    DATA: lt_poparallel TYPE cl_abap_parallel=>t_in_inst_tab,
          lt_one        LIKE lt_data,
          update_lines  TYPE TABLE FOR UPDATE zi_gateentry_hdr.

    DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).

    LOOP AT lt_data INTO DATA(ls_data) WHERE zgate IS INITIAL.
      CLEAR: lt_poparallel, lt_one.
      APPEND ls_data TO lt_one.

      INSERT NEW zbp_parallel(
        lt_po_details = CORRESPONDING #( lt_one )
      ) INTO TABLE lt_poparallel.

      lo_proc->run_inst(
        EXPORTING
          p_in_tab  = lt_poparallel
          p_debug   = abap_false
        IMPORTING
          p_out_tab = DATA(lt_finished) ).

      READ TABLE lt_finished INTO DATA(ls_finished) INDEX 1.
      IF sy-subrc <> 0 OR ls_finished-inst IS NOT BOUND.
        CONTINUE.
      ENDIF.

      DATA(lt_generated) = CAST zbp_parallel( ls_finished-inst )->it_po_final.
      READ TABLE lt_generated INTO DATA(w_g) INDEX 1.

      IF sy-subrc = 0 AND w_g-zgate IS NOT INITIAL.
        APPEND VALUE #( %tky           = ls_data-%tky
                        zgate          = w_g-zgate
                        %control-zgate = if_abap_behv=>mk-on ) TO update_lines.
      ENDIF.
    ENDLOOP.

    IF update_lines IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
        ENTITY hdr
          UPDATE FROM update_lines
        REPORTED DATA(lt_reported)
        FAILED DATA(lt_failed).
    ENDIF.
  ENDMETHOD.

      METHOD settransporter.
    " When Purchase Order is entered/changed -> Transporter = PO Supplier Full Name
    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        FIELDS ( ebeln trans )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_data).

    CHECK lt_data IS NOT INITIAL.

    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
          lv_supname   TYPE i_supplier-suppliername.

    LOOP AT lt_data INTO DATA(ls_data).
      CLEAR lv_supname.

      IF ls_data-ebeln IS NOT INITIAL.
        SELECT SINGLE sup~suppliername
          FROM i_purchaseorderapi01 AS po
          INNER JOIN i_supplier AS sup
            ON sup~supplier = po~supplier
          WHERE po~purchaseorder = @ls_data-ebeln
          INTO @lv_supname.
      ENDIF.

      " PO cleared or not found -> Transporter is cleared too
      APPEND VALUE #( %tky           = ls_data-%tky
                      trans          = lv_supname
                      %control-trans = if_abap_behv=>mk-on ) TO update_lines.
    ENDLOOP.

    MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        UPDATE FROM update_lines
      REPORTED DATA(lt_reported)
      FAILED DATA(lt_failed).
  ENDMETHOD.

  METHOD ref.

    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA: lt_update TYPE TABLE FOR UPDATE zi_gateentry_hdr,
          ls_update TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr,
          lv_date   TYPE d,
          lv_time   TYPE t.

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
      CLEAR ls_update.
      ls_update-%tky       = ls_header-%tky.
      ls_update-gateoutdt  = lv_date.
      ls_update-gateoutout = lv_time.
      APPEND ls_update TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
        ENTITY hdr
          UPDATE FIELDS ( gateoutdt gateoutout )
          WITH lt_update.
    ENDIF.

    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(result_read).

    result = VALUE #( FOR ls_hdr IN result_read
                      ( %tky   = ls_hdr-%tky
                        %param = ls_hdr ) ).

  ENDMETHOD.

  METHOD setgateindatetime.

    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        FIELDS ( gateindt gateinout )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_gate_entries).

    CHECK lt_gate_entries IS NOT INITIAL.

    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr,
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

    LOOP AT lt_gate_entries INTO DATA(ls_gate_entry).
      IF ls_gate_entry-gateindt IS INITIAL AND ls_gate_entry-gateinout IS INITIAL.
        CLEAR update_line.
        update_line-%tky      = ls_gate_entry-%tky.
        update_line-gateindt  = lv_date.
        update_line-gateinout = lv_time.
        APPEND update_line TO update_lines.
      ENDIF.
    ENDLOOP.

    IF update_lines IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
        ENTITY hdr
          UPDATE FIELDS ( gateindt gateinout )
          WITH update_lines.
    ENDIF.

  ENDMETHOD.

  METHOD setgateoutdatetime.
    " Stamp Gate Out Date on initial creation, and update Gate Out Time on every save
    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        FIELDS ( gateoutdt gateoutout )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA: update_lines TYPE TABLE FOR UPDATE zi_gateentry_hdr,
          update_line  TYPE STRUCTURE FOR UPDATE zi_gateentry_hdr,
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
      MODIFY ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
        ENTITY hdr
          UPDATE FROM update_lines
        REPORTED DATA(lt_reported)
        FAILED DATA(lt_failed).
    ENDIF.

  ENDMETHOD.

  METHOD get_instance_features.
    " Zgate is now assigned only on final Save, so:
    "   Zgate initial     -> NEW entry  -> Gross editable, Tare read-only
    "   Zgate not initial -> EDIT entry -> Tare editable,  Gross read-only
    READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
      ENTITY hdr
        FIELDS ( zgate mblnr )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    result = VALUE #( FOR ls_header IN lt_headers (
        %tky = ls_header-%tky

        %update           = COND #( WHEN ls_header-mblnr IS NOT INITIAL
                                    THEN if_abap_behv=>fc-o-disabled
                                    ELSE if_abap_behv=>fc-o-enabled )
        %action-creategrn = COND #( WHEN ls_header-mblnr IS NOT INITIAL
                                    THEN if_abap_behv=>fc-o-disabled
                                    ELSE if_abap_behv=>fc-o-enabled )
        %action-fetcht    = COND #( WHEN ls_header-mblnr IS NOT INITIAL
                                    THEN if_abap_behv=>fc-o-disabled
                                    ELSE if_abap_behv=>fc-o-enabled )

        %field-gross      = COND #( WHEN ls_header-zgate IS INITIAL
                                    THEN if_abap_behv=>fc-f-unrestricted
                                    ELSE if_abap_behv=>fc-f-read_only )
        %field-tare       = COND #( WHEN ls_header-zgate IS INITIAL
                                    THEN if_abap_behv=>fc-f-read_only
                                    ELSE if_abap_behv=>fc-f-unrestricted )
      ) ).

  ENDMETHOD.

  METHOD fetcht.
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

          READ ENTITIES OF zi_gateentry_hdr IN LOCAL MODE
            ENTITY hdr
              ALL FIELDS WITH CORRESPONDING #( keys )
            RESULT DATA(lt_hdr).

          result = VALUE #( FOR ls_hdr IN lt_hdr
                            ( %tky   = ls_hdr-%tky
                              %param = CORRESPONDING #( ls_hdr ) ) ).
        ENDIF.

      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
        LOOP AT keys INTO DATA(ls_key_dest).
          APPEND VALUE #( %tky = ls_key_dest-%tky ) TO failed-hdr.
          APPEND VALUE #(
            %tky = ls_key_dest-%tky
            %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                          text     = lx_dest->get_text( ) )
          ) TO reported-hdr.
        ENDLOOP.

      CATCH cx_web_http_client_error INTO DATA(lx_http).
        LOOP AT keys INTO DATA(ls_key_http).
          APPEND VALUE #( %tky = ls_key_http-%tky ) TO failed-hdr.
          APPEND VALUE #(
            %tky = ls_key_http-%tky
            %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                          text     = lx_http->get_text( ) )
          ) TO reported-hdr.
        ENDLOOP.

    ENDTRY.
  ENDMETHOD.

ENDCLASS.
