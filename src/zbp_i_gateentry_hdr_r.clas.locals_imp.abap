CLASS lhc_item DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS CalculateItemDetails  FOR DETERMINE ON MODIFY
      IMPORTING keys FOR item~CalculateItemDetails.

    METHODS setItemZgate          FOR DETERMINE ON MODIFY
      IMPORTING keys FOR item~setItemZgate.

    METHODS ValidateDocument      FOR VALIDATE ON SAVE
      IMPORTING keys FOR item~ValidateDocument.

    METHODS PostReturn FOR MODIFY
      IMPORTING keys FOR ACTION item~PostReturn RESULT result.

    METHODS setInitialBalance FOR DETERMINE ON MODIFY
      IMPORTING keys FOR item~setInitialBalance.

          METHODS setItemPlant FOR DETERMINE ON MODIFY
      IMPORTING keys FOR item~setItemPlant.

ENDCLASS.

CLASS lhc_zi_gateentry_hdr_r DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations
                FOR zi_gateentry_hdr_r RESULT result.
    METHODS get_global_authorizations   FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations
                FOR zi_gateentry_hdr_r RESULT result.
    METHODS validatestoragelocation     FOR VALIDATE ON SAVE
      IMPORTING keys FOR zi_gateentry_hdr_r~validatestoragelocation.

          METHODS fillFromGateEntry FOR DETERMINE ON MODIFY
      IMPORTING keys FOR zi_gateentry_hdr_r~fillFromGateEntry.
    METHODS ValidateGateEntry FOR VALIDATE ON SAVE
      IMPORTING keys FOR zi_gateentry_hdr_r~ValidateGateEntry.
          METHODS setRgpNo FOR DETERMINE ON SAVE
      IMPORTING keys FOR zi_gateentry_hdr_r~setRgpNo.
*    METHODS setdefaults1                FOR DETERMINE ON MODIFY
*      IMPORTING keys FOR zi_gateentry_hdr_r~setdefaults1.
*    METHODS setclockin                  FOR DETERMINE ON MODIFY
*      IMPORTING keys FOR zi_gateentry_hdr_r~setclockin.
*    METHODS setClockOut           FOR DETERMINE ON SAVE
*      IMPORTING keys FOR zi_gateentry_hdr_r~setClockOut.

ENDCLASS.

CLASS lsc_ZI_GATEENTRY_HDR_R DEFINITION INHERITING FROM cl_abap_behavior_saver.

  PUBLIC SECTION.
    " This global table holds the logs in memory until the user clicks "Save"
    CLASS-DATA: gt_return_logs TYPE TABLE OF ztret_log.

    " ADDED: Tracking table to prevent infinite loops during Save
    CLASS-DATA: gt_processed_keys TYPE TABLE OF sysuuid_x16.

  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.

ENDCLASS.

CLASS lhc_item IMPLEMENTATION.

  METHOD CalculateItemDetails.
    " Purpose: When Matnr entered inline, auto-fetch Maktx and Uom
    READ ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
      ENTITY item
        FIELDS ( Matnr )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    CHECK lt_items IS NOT INITIAL.

    " Filter items with Matnr filled
    DATA lt_filled LIKE lt_items.
    lt_filled = VALUE #(
      FOR ls IN lt_items WHERE ( Matnr IS NOT INITIAL ) ( ls )
    ).

    " Clear Maktx/Uom for rows where Matnr is blank
    DATA lt_clear TYPE TABLE FOR UPDATE ZI_GATEENTRY_hdr_R\\item.
    LOOP AT lt_items INTO DATA(ls_blank).
      IF ls_blank-Matnr IS INITIAL.
        APPEND VALUE #(
          %tky  = ls_blank-%tky
          Maktx = ''
          Uom   = ''
        ) TO lt_clear.
      ENDIF.
    ENDLOOP.

    IF lt_clear IS NOT INITIAL.
      MODIFY ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
        ENTITY item
          UPDATE FIELDS ( Maktx Uom )
          WITH lt_clear
        REPORTED DATA(lt_rep_clear).
    ENDIF.

    CHECK lt_filled IS NOT INITIAL.

    " Explicit types — avoids field unknown errors
    TYPES: BEGIN OF ty_desc,
             product            TYPE matnr,
             productdescription TYPE maktx,
           END OF ty_desc.

    TYPES: BEGIN OF ty_uom,
             product  TYPE matnr,
             baseunit TYPE meins,
           END OF ty_uom.

    DATA lt_desc TYPE STANDARD TABLE OF ty_desc WITH NON-UNIQUE KEY product.
    DATA lt_uom  TYPE STANDARD TABLE OF ty_uom  WITH NON-UNIQUE KEY product.

    " Fetch description in logon language
    SELECT Product, ProductDescription
      FROM I_ProductDescription
      FOR ALL ENTRIES IN @lt_filled
      WHERE Product  = @lt_filled-Matnr
        AND Language = @sy-langu
      INTO CORRESPONDING FIELDS OF TABLE @lt_desc.

    " Fallback without language filter
    IF lt_desc IS INITIAL.
      SELECT Product, ProductDescription
        FROM I_ProductDescription
        FOR ALL ENTRIES IN @lt_filled
        WHERE Product = @lt_filled-Matnr
        INTO CORRESPONDING FIELDS OF TABLE @lt_desc.
    ENDIF.

    " Fetch Base UoM
    SELECT Product, BaseUnit
      FROM I_Product
      FOR ALL ENTRIES IN @lt_filled
      WHERE Product = @lt_filled-Matnr
      INTO CORRESPONDING FIELDS OF TABLE @lt_uom.

    DATA lt_update TYPE TABLE FOR UPDATE ZI_GATEENTRY_hdr_R\\item.

    LOOP AT lt_filled INTO DATA(ls_item).
      DATA(lv_maktx) = VALUE maktx( ).
      DATA(lv_uom)   = VALUE meins( ).

      READ TABLE lt_desc INTO DATA(ls_desc)
        WITH KEY product = ls_item-Matnr.
      IF sy-subrc = 0.
        lv_maktx = ls_desc-productdescription.
      ENDIF.

      READ TABLE lt_uom INTO DATA(ls_uom)
        WITH KEY product = ls_item-Matnr.
      IF sy-subrc = 0.
        lv_uom = ls_uom-baseunit.
      ENDIF.

      " Material does not exist — show error, skip writeback
      IF lv_maktx IS INITIAL AND lv_uom IS INITIAL.
        APPEND VALUE #(
          %tky           = ls_item-%tky
          %msg           = new_message_with_text(
                             severity = if_abap_behv_message=>severity-error
                             text     = |Material { ls_item-Matnr } does not exist.|
                           )
          %element-Matnr = if_abap_behv=>mk-on
        ) TO reported-item.
        CONTINUE.
      ENDIF.

      APPEND VALUE #(
        %tky  = ls_item-%tky
        Maktx = lv_maktx
        Uom   = lv_uom
      ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
        ENTITY item
          UPDATE FIELDS ( Maktx Uom )
          WITH lt_update
        REPORTED DATA(lt_reported_calc).
    ENDIF.
  ENDMETHOD.

  METHOD setInitialBalance.
    " On creation, default the Balance to equal the Total Quantity
    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY item
        FIELDS ( Quantity ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    DATA lt_update TYPE TABLE FOR UPDATE zi_gateentry_hdr_r\\item.
    LOOP AT lt_items INTO DATA(ls_item).
      APPEND VALUE #( %tky = ls_item-%tky  BalanceQty = ls_item-Quantity ) TO lt_update.
    ENDLOOP.

    MODIFY ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY item UPDATE FIELDS ( BalanceQty ) WITH lt_update.
  ENDMETHOD.

    METHOD setItemPlant.
    " New item row -> Plant fixed to 1002 (IEC Mandideep)
    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY item
        FIELDS ( Werks )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    CHECK lt_items IS NOT INITIAL.

    MODIFY ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY item
        UPDATE FIELDS ( Werks )
        WITH VALUE #( FOR ls_item IN lt_items
                      ( %tky  = ls_item-%tky
                        Werks = '1002' ) )
      REPORTED DATA(lt_rep).
  ENDMETHOD.

  METHOD PostReturn.
    " 1. Read current item state
    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY item
        FIELDS ( Quantity ReturnQty BalanceQty )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    DATA lt_update TYPE TABLE FOR UPDATE zi_gateentry_hdr_r\\item.

    LOOP AT lt_items INTO DATA(ls_item).
      " 2. Get user input from the popup
      DATA(lv_delta_qty) = keys[ sy-tabix ]-%param-ReturnQty.
      DATA(lv_ret_date)  = keys[ sy-tabix ]-%param-ReturnDate.

      " 3. VALIDATION: Check against current Balance
      IF lv_delta_qty > ls_item-BalanceQty.
        APPEND VALUE #( %tky = ls_item-%tky ) TO failed-item.
        APPEND VALUE #(
          %tky = ls_item-%tky
          %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                        text     = |Cannot return { lv_delta_qty }. Only { ls_item-BalanceQty } remaining.| )
        ) TO reported-item.
        CONTINUE.
      ENDIF.

      " 4. MATH: Update cumulative totals safely using exact types
      DATA lv_new_return  LIKE ls_item-ReturnQty.
      DATA lv_new_balance LIKE ls_item-BalanceQty.

      lv_new_return  = ls_item-ReturnQty + lv_delta_qty.
      lv_new_balance = ls_item-BalanceQty - lv_delta_qty.

      APPEND VALUE #(
        %tky       = ls_item-%tky
        ReturnQty  = lv_new_return
        BalanceQty = lv_new_balance
        ReturnDate = lv_ret_date
      ) TO lt_update.

      " 5. LOG QUEUE: Prep the log for saving
      GET TIME STAMP FIELD DATA(lv_ts).

      " Generate UUID safely with Exception Handling
      DATA lv_log_uuid TYPE sysuuid_x16.
      TRY.
          lv_log_uuid = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error.
          " In the extremely rare event UUID generation fails, fallback to empty
          CLEAR lv_log_uuid.
      ENDTRY.

      APPEND VALUE #(
        log_uuid    = lv_log_uuid
        itemuuid    = ls_item-ItemUuid
        return_qty  = lv_delta_qty
        return_date = lv_ret_date
        return_time = sy-uzeit
        created_by  = sy-uname
        created_on  = lv_ts
      ) TO lsc_ZI_GATEENTRY_HDR_R=>gt_return_logs. " Add to global save queue

      " Return the updated record to the UI
      APPEND VALUE #( %tky = ls_item-%tky  %param = ls_item ) TO result.
    ENDLOOP.

    " 6. Update the Item Totals
    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
        ENTITY item
          UPDATE FIELDS ( ReturnQty BalanceQty ReturnDate )
          WITH lt_update.
    ENDIF.
  ENDMETHOD.

  METHOD setItemZgate.
    " Purpose: Copy Zgate from Header to Item on creation
    READ ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
      ENTITY item
        FIELDS ( Zgate )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    READ ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
      ENTITY item BY \_ADV_HEADr
        FIELDS ( Zgate )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers)
      LINK DATA(lt_link).

    " Correct type — root entity path, not item entity name
    DATA: update_lines TYPE TABLE FOR UPDATE ZI_GATEENTRY_hdr_R\\item,
          update_line  TYPE STRUCTURE FOR UPDATE ZI_GATEENTRY_hdr_R\\item.

    LOOP AT lt_items INTO DATA(ls_item).
      READ TABLE lt_link INTO DATA(ls_link)
        WITH KEY source-%tky = ls_item-%tky.
      IF sy-subrc = 0.
        READ TABLE lt_headers INTO DATA(ls_hdr)
          WITH KEY %tky = ls_link-target-%tky.
        IF sy-subrc = 0
          AND ls_hdr-Zgate  IS NOT INITIAL
          AND ls_item-Zgate IS INITIAL.
          update_line-%tky  = ls_item-%tky.
          update_line-Zgate = ls_hdr-Zgate.
          APPEND update_line TO update_lines.
        ENDIF.
      ENDIF.
    ENDLOOP.

    IF update_lines IS NOT INITIAL.
      MODIFY ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
        ENTITY item
          UPDATE FIELDS ( Zgate )
          WITH update_lines
        REPORTED DATA(lt_reported).
    ENDIF.
  ENDMETHOD.


  METHOD ValidateDocument.
    " Purpose: No duplicate Material in same Gate Entry
    " Material is NOT mandatory — blank is allowed
    READ ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
      ENTITY item
        FIELDS ( Matnr Zid ItemUuid )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    LOOP AT lt_items INTO DATA(ls_item).

      " Skip duplicate check if Matnr is blank — blank is allowed
      CHECK ls_item-Matnr IS NOT INITIAL.

      " Check: No duplicate Material in same Gate Entry
      SELECT SINGLE @abap_true
        FROM ztgate_itm_r_n
        WHERE matnr    = @ls_item-Matnr
          AND zid      = @ls_item-Zid
          AND itemuuid <> @ls_item-ItemUuid
        INTO @DATA(lv_duplicate).

      IF lv_duplicate = abap_true.
        APPEND VALUE #( %tky = ls_item-%tky )
          TO failed-item.
        APPEND VALUE #(
          %tky           = ls_item-%tky
          %msg           = new_message_with_text(
                             severity = if_abap_behv_message=>severity-error
                             text     = 'This Material already exists in this Gate Entry.'
                           )
          %element-Matnr = if_abap_behv=>mk-on
        ) TO reported-item.
      ENDIF.

    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_zi_gateentry_hdr_r IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD ValidateStorageLocation.
    READ ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
      ENTITY ZI_GATEENTRY_hdr_R
        FIELDS ( Type )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    LOOP AT lt_items INTO DATA(ls_item).
      IF ls_item-Type IS INITIAL.
        APPEND VALUE #( %tky = ls_item-%tky )
          TO failed-zi_gateentry_hdr_r.
        APPEND VALUE #(
          %tky          = ls_item-%tky
          %msg          = new_message_with_text(
                            severity = if_abap_behv_message=>severity-error
                            text     = 'Please Select Gate type'
                          )
          %element-Type = if_abap_behv=>mk-on
        ) TO reported-zi_gateentry_hdr_r.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

*  METHOD fillFromGateEntry.
*    " Purpose: When Gate Entry No is selected, copy details from Gate Entry app
*    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_r
*        FIELDS ( Zgate )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    CHECK lt_headers IS NOT INITIAL.
*
*    SELECT zgate, plant, vehno, oname, drvlicen,
*           gateindt, gateinout, gateoutdt, gateoutout
*      FROM ztgate_hdr_s
*      FOR ALL ENTRIES IN @lt_headers
*      WHERE zgate = @lt_headers-Zgate
*      INTO TABLE @DATA(lt_gate).
*
*    DATA lt_hdr_upd TYPE TABLE FOR UPDATE zi_gateentry_hdr_r.
*
*    LOOP AT lt_headers INTO DATA(ls_hdr).
*      " If Zgate cleared or not found -> fields get cleared
*      DATA(ls_gate) = VALUE #( lt_gate[ zgate = ls_hdr-Zgate ] OPTIONAL ).
*
*      APPEND VALUE #( %tky       = ls_hdr-%tky
*                      Plant      = ls_gate-plant
*                      Vehno      = ls_gate-vehno
*                      Oname      = ls_gate-oname
*                      Drvlicen   = ls_gate-drvlicen
*                      Gateindt   = ls_gate-gateindt
*                      Gateinout  = ls_gate-gateinout
*                      Gateoutdt  = ls_gate-gateoutdt
*                      Gateoutout = ls_gate-gateoutout ) TO lt_hdr_upd.
*    ENDLOOP.
*
*    MODIFY ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_r
*        UPDATE FIELDS ( Plant Vehno Oname Drvlicen
*                        Gateindt Gateinout Gateoutdt Gateoutout )
*        WITH lt_hdr_upd
*      REPORTED DATA(lt_rep_hdr).
*
*    " Also push the Gate No down to items already created
*    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_r BY \_ADV_itemR
*        FIELDS ( Zgate )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_items)
*      LINK DATA(lt_link).
*
*    DATA lt_itm_upd TYPE TABLE FOR UPDATE zi_gateentry_hdr_r\\item.
*
*    LOOP AT lt_link INTO DATA(ls_link).
*      DATA(ls_parent) = VALUE #( lt_headers[ %tky = ls_link-source-%tky ] OPTIONAL ).
*      APPEND VALUE #( %tky  = ls_link-target-%tky
*                      Zgate = ls_parent-Zgate ) TO lt_itm_upd.
*    ENDLOOP.
*
*    IF lt_itm_upd IS NOT INITIAL.
*      MODIFY ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
*        ENTITY item
*          UPDATE FIELDS ( Zgate )
*          WITH lt_itm_upd
*        REPORTED DATA(lt_rep_itm).
*    ENDIF.
*  ENDMETHOD.

  METHOD fillFromGateEntry.
    " Purpose: When Gate Entry No is selected, copy details from Gate Register app
    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY zi_gateentry_hdr_r
        FIELDS ( Zgate )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    CHECK lt_headers IS NOT INITIAL.

    SELECT zgate, plant, vehno, oname, drvlicen,
           gateindt, gateinout, gateoutdt, gateoutout
      FROM ztgate_reg
      FOR ALL ENTRIES IN @lt_headers
      WHERE zgate = @lt_headers-Zgate
      INTO TABLE @DATA(lt_gate).

    DATA lt_hdr_upd TYPE TABLE FOR UPDATE zi_gateentry_hdr_r.

    LOOP AT lt_headers INTO DATA(ls_hdr).
      " If Zgate cleared or not found -> fields get cleared
      DATA(ls_gate) = VALUE #( lt_gate[ zgate = ls_hdr-Zgate ] OPTIONAL ).

      APPEND VALUE #( %tky       = ls_hdr-%tky
                      Plant      = ls_gate-plant
                      Vehno      = ls_gate-vehno
                      Oname      = ls_gate-oname
                      Drvlicen   = ls_gate-drvlicen
                      Gateindt   = ls_gate-gateindt
                      Gateinout  = ls_gate-gateinout
                      Gateoutdt  = ls_gate-gateoutdt
                      Gateoutout = ls_gate-gateoutout ) TO lt_hdr_upd.
    ENDLOOP.

    MODIFY ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY zi_gateentry_hdr_r
        UPDATE FIELDS ( Plant Vehno Oname Drvlicen
                        Gateindt Gateinout Gateoutdt Gateoutout )
        WITH lt_hdr_upd
      REPORTED DATA(lt_rep_hdr).

    " Also push the Gate No down to items already created
    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY zi_gateentry_hdr_r BY \_ADV_itemR
        FIELDS ( Zgate )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items)
      LINK DATA(lt_link).

    DATA lt_itm_upd TYPE TABLE FOR UPDATE zi_gateentry_hdr_r\\item.

    LOOP AT lt_link INTO DATA(ls_link).
      DATA(ls_parent) = VALUE #( lt_headers[ %tky = ls_link-source-%tky ] OPTIONAL ).
      APPEND VALUE #( %tky  = ls_link-target-%tky
                      Zgate = ls_parent-Zgate ) TO lt_itm_upd.
    ENDLOOP.

    IF lt_itm_upd IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
        ENTITY item
          UPDATE FIELDS ( Zgate )
          WITH lt_itm_upd
        REPORTED DATA(lt_rep_itm).
    ENDIF.
  ENDMETHOD.

*  METHOD ValidateGateEntry.
*    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
*      ENTITY zi_gateentry_hdr_r
*        FIELDS ( Zgate )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    DATA: lv_exists TYPE abap_bool,
*          lv_used   TYPE abap_bool,
*          lv_text   TYPE string.
*
*    LOOP AT lt_headers INTO DATA(ls_hdr).
*      CLEAR: lv_exists, lv_used, lv_text.
*
*      IF ls_hdr-Zgate IS INITIAL.
*        lv_text = 'Please select a Gate Entry No'.
*      ELSE.
*        SELECT SINGLE @abap_true FROM ztgate_hdr_s
*          WHERE zgate = @ls_hdr-Zgate
*          INTO @lv_exists.
*
*        SELECT SINGLE @abap_true FROM ztgate_hdr_r
*          WHERE zgate = @ls_hdr-Zgate
*            AND zid  <> @ls_hdr-zid
*          INTO @lv_used.
*
*        IF lv_exists = abap_false.
*          lv_text = |Gate Entry { ls_hdr-Zgate } does not exist|.
*        ELSEIF lv_used = abap_true.
*          lv_text = |Gate Entry { ls_hdr-Zgate } is already used in another RGP/NRGP|.
*        ENDIF.
*      ENDIF.
*
*      IF lv_text IS NOT INITIAL.
*        APPEND VALUE #( %tky = ls_hdr-%tky ) TO failed-zi_gateentry_hdr_r.
*        APPEND VALUE #( %tky           = ls_hdr-%tky
*                        %msg           = new_message_with_text(
*                                           severity = if_abap_behv_message=>severity-error
*                                           text     = lv_text )
*                        %element-Zgate = if_abap_behv=>mk-on ) TO reported-zi_gateentry_hdr_r.
*      ENDIF.
*    ENDLOOP.
*  ENDMETHOD.

  METHOD ValidateGateEntry.
    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY zi_gateentry_hdr_r
        FIELDS ( Zgate )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA: lv_exists TYPE abap_bool,
          lv_used   TYPE abap_bool,
          lv_text   TYPE string.

    LOOP AT lt_headers INTO DATA(ls_hdr).
      CLEAR: lv_exists, lv_used, lv_text.

      IF ls_hdr-Zgate IS INITIAL.
        lv_text = 'Please select a Gate Entry No'.
      ELSE.
        " Gate Entry must exist in the Gate Register app
        SELECT SINGLE @abap_true FROM ztgate_reg
          WHERE zgate = @ls_hdr-Zgate
          INTO @lv_exists.

        " ...and must not already be used in another RGP/NRGP
        SELECT SINGLE @abap_true FROM ztgate_hdr_r
          WHERE zgate = @ls_hdr-Zgate
            AND zid  <> @ls_hdr-zid
          INTO @lv_used.

        IF lv_exists = abap_false.
          lv_text = |Gate Entry { ls_hdr-Zgate } does not exist|.
        ELSEIF lv_used = abap_true.
          lv_text = |Gate Entry { ls_hdr-Zgate } is already used in another RGP/NRGP|.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_hdr-%tky ) TO failed-zi_gateentry_hdr_r.
        APPEND VALUE #( %tky           = ls_hdr-%tky
                        %msg           = new_message_with_text(
                                           severity = if_abap_behv_message=>severity-error
                                           text     = lv_text )
                        %element-Zgate = if_abap_behv=>mk-on ) TO reported-zi_gateentry_hdr_r.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


    METHOD setRgpNo.
    " RGP/NRGP No from number range ZRGPNO - only on final Create of a NEW entry
    READ ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
      ENTITY zi_gateentry_hdr_r
        FIELDS ( RgpNo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_hdr).

    DELETE lt_hdr WHERE RgpNo IS NOT INITIAL.
    CHECK lt_hdr IS NOT INITIAL.

    DATA: lt_in  TYPE cl_abap_parallel=>t_in_inst_tab,
          lt_upd TYPE TABLE FOR UPDATE zi_gateentry_hdr_r.

    DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).

    LOOP AT lt_hdr INTO DATA(ls_hdr).
      CLEAR lt_in.
      INSERT NEW zcl_nr_parallel( iv_object = 'ZRGPNO' ) INTO TABLE lt_in.

      lo_proc->run_inst(
        EXPORTING
          p_in_tab  = lt_in
          p_debug   = abap_false
        IMPORTING
          p_out_tab = DATA(lt_out) ).

      READ TABLE lt_out INTO DATA(ls_out) INDEX 1.
      IF sy-subrc = 0 AND ls_out-inst IS BOUND.
        DATA(lo_nr) = CAST zcl_nr_parallel( ls_out-inst ).
        IF lo_nr->mv_number IS NOT INITIAL.
          APPEND VALUE #( %tky           = ls_hdr-%tky
                          RgpNo          = lo_nr->mv_number
                          %control-RgpNo = if_abap_behv=>mk-on ) TO lt_upd.
          CONTINUE.
        ENDIF.
      ENDIF.

      APPEND VALUE #( %tky = ls_hdr-%tky
                      %msg = new_message_with_text(
                               severity = if_abap_behv_message=>severity-error
                               text     = 'RGP/NRGP No could not be generated (number range ZRGPNO)' )
                    ) TO reported-zi_gateentry_hdr_r.
    ENDLOOP.

    IF lt_upd IS NOT INITIAL.
      MODIFY ENTITIES OF zi_gateentry_hdr_r IN LOCAL MODE
        ENTITY zi_gateentry_hdr_r
          UPDATE FROM lt_upd
        REPORTED DATA(lt_rep)
        FAILED DATA(lt_fail).
    ENDIF.
  ENDMETHOD.

*  METHOD setDefaults1.
*    DATA lt_poparallel TYPE cl_abap_parallel=>t_in_inst_tab.
*
*    READ ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
*      ENTITY ZI_GATEENTRY_hdr_R
*        ALL FIELDS
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_data).
*
*    READ TABLE lt_data INTO DATA(w_data) INDEX 1.
*    IF w_data-Zgate IS INITIAL.
*      DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).
*      INSERT NEW zRGP_parallel( lt_po_details = CORRESPONDING #( lt_data ) )
*        INTO TABLE lt_poparallel.
*
*      IF lt_poparallel IS NOT INITIAL.
*        lo_proc->run_inst(
*          EXPORTING p_in_tab = lt_poparallel  p_debug = abap_false
*          IMPORTING p_out_tab = DATA(lt_finished)
*        ).
*        READ TABLE lt_finished INTO DATA(ls_finished) INDEX 1.
*        DATA(lo_instance) = CAST zRGP_parallel( ls_finished-inst ).
*        DATA(lt_generated) = lo_instance->it_po_final.
*        READ TABLE lt_generated INTO DATA(w_g) INDEX 1.
*
*        DATA: update_lines TYPE TABLE FOR UPDATE ZI_GATEENTRY_hdr_R,
*              update_line  TYPE STRUCTURE FOR UPDATE ZI_GATEENTRY_hdr_R.
*
*        LOOP AT keys INTO DATA(key).
*          IF line_exists( lt_data[ zid = key-zid ] ).
*            update_line-%tky  = key-%tky.
*            update_line-Zgate = w_g-zgate.
*            APPEND update_line TO update_lines.
*          ENDIF.
*        ENDLOOP.
*
*        IF update_lines IS NOT INITIAL.
*          MODIFY ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
*            ENTITY ZI_GATEENTRY_hdr_R
*              UPDATE FIELDS ( Zgate )
*              WITH update_lines
*            REPORTED DATA(reported1)
*            FAILED   DATA(failed1)
*            MAPPED   DATA(mapped1).
*        ENDIF.
*      ENDIF.
*    ENDIF.
*  ENDMETHOD.
*
*  METHOD setClockIn.
*    READ ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
*      ENTITY ZI_GATEENTRY_hdr_R
*        FIELDS ( gateindt gateinout )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    DATA: update_lines TYPE TABLE FOR UPDATE ZI_GATEENTRY_hdr_R,
*          update_line  TYPE STRUCTURE FOR UPDATE ZI_GATEENTRY_hdr_R.
*    DATA lv_date TYPE d.
*    DATA lv_time TYPE t.
*
*    TRY.
*        CONVERT UTCLONG utclong_current( )
*          INTO DATE lv_date TIME lv_time TIME ZONE 'INDIA'.
*      CATCH cx_sy_conversion_no_date_time.
*        lv_date = cl_abap_context_info=>get_system_date( ).
*        lv_time = cl_abap_context_info=>get_system_time( ).
*    ENDTRY.
*
*    LOOP AT lt_headers INTO DATA(ls_header).
*      IF ls_header-gateindt IS INITIAL AND ls_header-gateinout IS INITIAL.
*        update_line-%tky      = ls_header-%tky.
*        update_line-gateindt  = lv_date.
*        update_line-gateinout = lv_time.
*        APPEND update_line TO update_lines.
*      ENDIF.
*    ENDLOOP.
*
*    IF update_lines IS NOT INITIAL.
*      MODIFY ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
*        ENTITY ZI_GATEENTRY_hdr_R
*          UPDATE FIELDS ( gateindt gateinout )
*          WITH update_lines
*        REPORTED DATA(lt_reported).
*    ENDIF.
*  ENDMETHOD.
*
*  METHOD setClockOut.
*    " Purpose: Stamp Gate Out time on Header when clicking Save
*    READ ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
*      ENTITY ZI_GATEENTRY_hdr_R
*        FIELDS ( gateoutdt gateoutout )
*        WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    SORT lt_headers BY %tky.
*    DELETE ADJACENT DUPLICATES FROM lt_headers COMPARING %tky.
*
*    DATA: update_lines TYPE TABLE FOR UPDATE ZI_GATEENTRY_hdr_R,
*          update_line  TYPE STRUCTURE FOR UPDATE ZI_GATEENTRY_hdr_R.
*    DATA lv_date TYPE d.
*    DATA lv_time TYPE t.
*
*    TRY.
*        CONVERT UTCLONG utclong_current( )
*          INTO DATE lv_date TIME lv_time TIME ZONE 'INDIA'.
*      CATCH cx_sy_conversion_no_date_time.
*        lv_date = cl_abap_context_info=>get_system_date( ).
*        lv_time = cl_abap_context_info=>get_system_time( ).
*    ENDTRY.
*
*    LOOP AT lt_headers INTO DATA(ls_header).
*
*      " =====================================================================
*      " LOOP BREAKER: This is what stops LCX_ABAP_BEHV_DETVAL_ERROR
*      " =====================================================================
*      READ TABLE lsc_ZI_GATEENTRY_HDR_R=>gt_processed_keys TRANSPORTING NO FIELDS WITH KEY table_line = ls_header-zid.
*      IF sy-subrc = 0.
*        CONTINUE.
*      ENDIF.
*
*      APPEND ls_header-zid TO lsc_ZI_GATEENTRY_HDR_R=>gt_processed_keys.
*      " =====================================================================
*
*      update_line-%tky = ls_header-%tky.
*
*      IF ls_header-gateoutdt IS INITIAL OR ls_header-gateoutdt = '00000000'.
*        update_line-gateoutdt = lv_date.
*        update_line-%control-gateoutdt = if_abap_behv=>mk-on.
*      ENDIF.
*
*      update_line-gateoutout = lv_time.
*      update_line-%control-gateoutout = if_abap_behv=>mk-on.
*      APPEND update_line TO update_lines.
*      CLEAR update_line.
*    ENDLOOP.
*
*    IF update_lines IS NOT INITIAL.
*      MODIFY ENTITIES OF ZI_GATEENTRY_hdr_R IN LOCAL MODE
*        ENTITY ZI_GATEENTRY_hdr_R
*          UPDATE FROM update_lines
*        REPORTED DATA(lt_reported).
*    ENDIF.
*
*  ENDMETHOD.

ENDCLASS.

CLASS lsc_ZI_GATEENTRY_HDR_R IMPLEMENTATION.
  METHOD save_modified.
    " This automatically inserts our logs into the DB exactly when the draft is activated/saved!
    IF gt_return_logs IS NOT INITIAL.
      INSERT ztret_log FROM TABLE @gt_return_logs.
    ENDIF.

    " 2. CLEAR MEMORY: Reset our loop breakers and logs for the next transaction!
    CLEAR gt_return_logs.
    CLEAR gt_processed_keys.
  ENDMETHOD.

ENDCLASS.
