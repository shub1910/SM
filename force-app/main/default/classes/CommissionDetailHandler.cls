public with sharing class CommissionDetailHandler {
    List<Commission_Detail__c> recordNewList = new List<Commission_Detail__c>();
    List<Commission_Detail__c> recordOldList = new List<Commission_Detail__c>();
    Map<Id, Commission_Detail__c> recordNewMap = new Map<Id, Commission_Detail__c>();
    Map<Id, Commission_Detail__c> recordOldMap = new Map<Id,Commission_Detail__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    //Boolean isInsert, isUpdate, isDelete, isUndelete, invoicesInserted = false;
    public static boolean recursionController = false;

    public CommissionDetailHandler(List<Commission_Detail__c> newList, List<Commission_Detail__c> oldList, Map<Id, Commission_Detail__c> newMap, Map<Id, Commission_Detail__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        this.isDelete = isDelete;
        this.isUndelete = isUndelete;
    }
    
    public void BeforeInsertEvent() {
       
    }
    
    public void BeforeUpdateEvent() {
        
    }
    
    public void BeforeDeleteEvent() {
    }
    
      public void AfterInsertEvent() {  // Added by manju
          Set<Id> customerUnitIdsForShaveOff = new Set<Id>();
          List<Id> externalCommissionIds = new List<Id>();
          List<AP_Invoice__c> apInvoicesToInsert = new List<AP_Invoice__c>();
          
          for(Commission_Detail__c cd : recordNewList) {
              if (cd.Customer_Unit__c != null) {
                  customerUnitIdsForShaveOff.add(cd.Customer_Unit__c);
              }

              if(cd.Commission_Category__c == 'External Commission') {
                  externalCommissionIds.add(cd.Id);
                  
                  /*AP_Invoice__c apinv = new AP_Invoice__c(
                      Commission_Detail__c = cd.Id,
                      Invoice_Type__c = 'Commission Payables',
                      Invoice_Description__c = 'AP Invoice for Commission Detail: '+ cd.Name,
                      is_FGR__c = false,
                      Customer_Unit__c = cd.Customer_Unit__c,
                      Sales_Booking__c = cd.Sales_Booking__c,
                      Due_Amount__c = cd.Total_Broker_Commission_Amount__c,
                      Billing_Date__c = Date.today(),
                      Invoice_Category__c = 'Proforma'
                  );
                  apInvoicesToInsert.add(apinv);*/
                  apInvoicesToInsert.add(CommissionDetailHelper.buildInvoice(
                      cd,
                      null,
                      cd.Agency__c,
                      cd.Broker_Commission_Amount_Formula__c,
                      cd.Broker_Commission_Percent__c,
                      'External',
                      cd.VAT_Amount__c,
                      cd.VAT_Percentage__c != null ? Decimal.valueOf(cd.VAT_Percentage__c) : null,
                      false,
                      'Actual'
                  ));
              }
          }

          updateShaveOffStatusForCommissionDetails(customerUnitIdsForShaveOff);
          
          if(!apInvoicesToInsert.isEmpty()) {
              insert apInvoicesToInsert;
              //invoicesInserted = true;
          }
          
          /*if (invoicesInserted) {
              List<APInvoiceItemHelper.InvoiceRequest> itemRequests = new List<APInvoiceItemHelper.InvoiceRequest>();
              for (AP_Invoice__c inv : apInvoicesToInsert) {
                  itemRequests.add(new APInvoiceItemHelper.InvoiceRequest(inv, inv.Invoice_Type__c));
              }
              try {
                  APInvoiceItemHelper.createItems(itemRequests);
              } catch (Exception e) {
                  system.debug('Invoice Item Exception ' + e.getMessage());
              }
          }*/
          
          if(!externalCommissionIds.isEmpty()) {
              System.enqueueJob(
                  new InvoicePDFQueueable(externalCommissionIds)
              );
          }
          // NOTE for QA/UAT promotion: re-add CommissionDetailHelper.syncToCREonStatusNew(...) here —
          // that call exists in UAT's handler but its helper method is not in vvkdev yet (CRE-sync workstream).
          //refreshHasRejectedCommission(this.recordNewList);
          refreshHasRejectedCommission(this.recordNewList);

          //Set DP_Paid_Date_Commission__c on the Customer Unit once DP (Immediate), Registration and Admin invoices are all Paid.
          // Date = latest transaction Value_Date__c; skipped if the unit already has a date.
          updateDPPaidDateOnCustomerUnit();


          //CommissionDetailHelper.syncToCREonStatusNew(this.recordNewList, this.recordOldMap);
    }

    private void updateShaveOffStatusForCommissionDetails(Set<Id> customerUnitIds) {
        if (customerUnitIds == null || customerUnitIds.isEmpty()) {
            return;
        }

        Map<Id, Boolean> customerUnitToShaveOff = CustomerUnitShaveOffService.getShaveOffByCustomerUnit(customerUnitIds);
        List<Customer_Unit__c> customerUnitsToUpdate = new List<Customer_Unit__c>();

        for (Id customerUnitId : customerUnitToShaveOff.keySet()) {
            Boolean shaveOff = customerUnitToShaveOff.get(customerUnitId);
            if (shaveOff == null) {
                continue;
            }

            customerUnitsToUpdate.add(new Customer_Unit__c(
                Id = customerUnitId,
                Shave_Off_Status__c = shaveOff ? 'Yes' : 'No'
            ));
        }

        if (!customerUnitsToUpdate.isEmpty()) {
            update customerUnitsToUpdate;
        }
    }

 
    public void AfterUpdateEvent() {
        //CommissionDetailHelper.syncToOracle(this.recordNewMap,this.recordOldMap);
        CommissionDetailHelper.createCommissionPayables(this.recordNewMap,this.recordOldMap);
        // NOTE for QA/UAT promotion: re-add syncToCREonStatusNew here (see AfterInsertEvent note).
        //refreshHasRejectedCommission(this.recordNewList);
        refreshHasRejectedCommission(this.recordNewList);

        //CommissionDetailHelper.syncToOracle(this.recordNewMap,this.recordOldMap);
        //CommissionDetailHelper.createCommissionPayables(this.recordNewMap,this.recordOldMap);
        //CommissionDetailHelper.syncToCREonStatusNew(this.recordNewList, this.recordOldMap);
        CommissionDetailHelper.syncCancellationToCRE(this.recordNewList, this.recordOldMap);
    }

    private void updateDPPaidDateOnCustomerUnit() {
        Set<Id> unitIds = new Set<Id>();
        for(Commission_Detail__c cd : recordNewList) {
            if(cd.Customer_Unit__c != null) {
                unitIds.add(cd.Customer_Unit__c);
            }
        }
        if(unitIds.isEmpty()) return;
        
        Map<Id, Date> dpPaidDates = CommissionDateHelper.getDPPaidDates(unitIds);
        if(dpPaidDates.isEmpty()) return;
        
        List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
        for(Id unitId : dpPaidDates.keySet()) {
            unitsToUpdate.add(new Customer_Unit__c(
                Id = unitId,
                DP_Paid_Date_Commission__c = dpPaidDates.get(unitId)
            ));
        }
        update unitsToUpdate;
    }
    
    // Booking flag: true when the NEWEST CD of any line (internal/external/bonus) is Rejected.
    // Drives the Retrigger Commission action visibility on the record page.
    private static Boolean rejectedFlagRunning = false;
    public static void refreshHasRejectedCommission(List<Commission_Detail__c> cds) {
        if (rejectedFlagRunning) return;
        Set<Id> sbIds = new Set<Id>();
        for (Commission_Detail__c cd : cds) {
            if (cd.Sales_Booking__c != null) sbIds.add(cd.Sales_Booking__c);
        }
        if (sbIds.isEmpty()) return;

        Map<Id, Map<String, String>> latestStatusByLine = new Map<Id, Map<String, String>>();
        for (Commission_Detail__c cd : [SELECT Sales_Booking__c, Status__c, Commission_Category__c, Type__c,
                                            RecordType.DeveloperName
                                        FROM Commission_Detail__c WHERE Sales_Booking__c IN :sbIds
                                        ORDER BY CreatedDate DESC, Id DESC]) {
            String line = CommissionRetriggerAction.classifyLine(cd);
            if (line == 'UNKNOWN') continue; // legacy rows without RT/category don't drive visibility
            if (!latestStatusByLine.containsKey(cd.Sales_Booking__c)) {
                latestStatusByLine.put(cd.Sales_Booking__c, new Map<String, String>());
            }
            Map<String, String> lines = latestStatusByLine.get(cd.Sales_Booking__c);
            if (!lines.containsKey(line)) lines.put(line, cd.Status__c);
        }

        List<Sales_Booking__c> toUpdate = new List<Sales_Booking__c>();
        for (Sales_Booking__c sb : [SELECT Id, Has_Rejected_Commission__c FROM Sales_Booking__c WHERE Id IN :sbIds]) {
            Boolean hasRejected = false;
            Map<String, String> lines = latestStatusByLine.get(sb.Id);
            if (lines != null) {
                for (String status : lines.values()) {
                    if (status == 'Rejected') { hasRejected = true; break; }
                }
            }
            if (sb.Has_Rejected_Commission__c != hasRejected) {
                toUpdate.add(new Sales_Booking__c(Id = sb.Id, Has_Rejected_Commission__c = hasRejected));
            }
        }
        if (!toUpdate.isEmpty()) {
            rejectedFlagRunning = true;
            update toUpdate;
            rejectedFlagRunning = false;
        }
    }
    
    /*
    public void AfterDeleteEvent(){
    }

    public void AfterUndeleteEvent(){
    }
    */
}