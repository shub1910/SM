global class FGRInvoiceBatch implements Database.Batchable<SObject> {
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Start_Date__c, Due_Date__c, FGR_Amount__c, Installment_No__c, Invoiced__c, Paid__c, Status__c, Mode_Of_Payment__c, 
            Fixed_Guaranteed_Returns__c,
            Fixed_Guaranteed_Returns__r.Id,
            Fixed_Guaranteed_Returns__r.Customer_Unit__c,
            Fixed_Guaranteed_Returns__r.Sales_Booking__c,
            Fixed_Guaranteed_Returns__r.POA__c,
            Fixed_Guaranteed_Returns__r.Name,
            Fixed_Guaranteed_Returns__r.Handover_Date__c,
            Fixed_Guaranteed_Returns__r.Project__c,
            Fixed_Guaranteed_Returns__r.status__c
            FROM FGR_Payment_Schedule__c
            WHERE Invoiced__c = false AND Due_Date__c <= TODAY and Fixed_Guaranteed_Returns__r.status__c='Confirmed'
            
        ]);
        //Invoiced__c = false AND Due_Date__c <= TODAY
    }
    
    global void execute(Database.BatchableContext bc, List<FGR_Payment_Schedule__c> scope) {
        List<AP_Invoice__c> invoicesToInsert = new List<AP_Invoice__c>();
        List<Invoice_Item__c> invoiceItemsToInsert = new List<Invoice_Item__c>();
        List<FGR_Payment_Schedule__c> schedulesToUpdate = new List<FGR_Payment_Schedule__c>();
        Set<Id> fgrsToStopInvoicing = new Set<Id>();
        List<Fixed_Guaranteed_Returns__c> fgrToUpdatePOA = new List<Fixed_Guaranteed_Returns__c>();
        List<Task> tasksToCreate = new List<Task>();
        Set<Id> projectIds = new Set<Id>();
        Map<Id,Transaction_Type__c> tpMapWithProjectIds = new Map<Id,Transaction_Type__c>();
        for (FGR_Payment_Schedule__c fs : scope) {
            if(fs.Fixed_Guaranteed_Returns__r.Project__c != null){
                System.debug('fs.Fixed_Guaranteed_Returns__r.Project__c @@ -- '+fs.Fixed_Guaranteed_Returns__r.Project__c);
                projectIds.add(fs.Fixed_Guaranteed_Returns__r.Project__c);
            }
        }
        Group gp = [SELECT Id FROM Group WHERE Type = 'Queue' AND DeveloperName = 'FGR_Finance_Queue'];
        List<Transaction_Type__c> tpList = [SELECT id, SF_Transaction_Type_Name__c, Project__c,
                                            Transaction_Category__c from Transaction_Type__c
                                            WHERE Transaction_Category__c = 'Debit note' AND Project__c IN: projectIds];
        System.debug('TPLIST @@-- '+JSON.serializePretty(tpList));
        for(Transaction_Type__c tp : tpList){
            System.debug('tp.Project__c,tp @@--- '+tp.Project__c + '  '+tp);
            tpMapWithProjectIds.put(tp.Project__c,tp);
        }
        
        
        for (FGR_Payment_Schedule__c sched : scope) {
            Fixed_Guaranteed_Returns__c fgr = sched.Fixed_Guaranteed_Returns__r;
            
            System.debug('FGR @@ --- '+fgr);
            
            if (sched.Fixed_Guaranteed_Returns__r.POA__c == true) {
                Continue;
            }
            if (sched.Due_Date__c > sched.Fixed_Guaranteed_Returns__r.Handover_Date__c) {
                fgrsToStopInvoicing.add(sched.Fixed_Guaranteed_Returns__c);
                Task financeTask = new Task(
                    Subject = 'Upload POA for ' + sched.Fixed_Guaranteed_Returns__r.Name,
                    WhatId = sched.Fixed_Guaranteed_Returns__c,
                    Status = 'Open',
                    Description = 'Installment date is after handover date. Please upload POA to resume payments.',
                    ActivityDate = Date.today().addDays(2),
                    OwnerId = gp.Id
                );
                tasksToCreate.add(financeTask);
                fgrToUpdatePOA.add(new Fixed_Guaranteed_Returns__c(
                    Id = sched.Fixed_Guaranteed_Returns__c,
                    POA__c = true
                ));
                
                continue;
            }
            else{
                System.debug('sched.Fixed_Guaranteed_Returns__r.Status__c @@ -- '+sched.Fixed_Guaranteed_Returns__r.status__c);
                if(sched.Fixed_Guaranteed_Returns__r.status__c == 'Confirmed'){
                    System.debug('in inovice creationif cond ');   
                    
                    AP_Invoice__c invoice = new AP_Invoice__c(
                        Invoice_Type__c = 'FGR',
                        is_FGR__c = true,
                        Invoice_Description__c = 'FGR Payment - Installment #' + sched.Installment_No__c,
                        Customer_Unit__c = fgr.Customer_Unit__c,
                        Sales_Booking__c = fgr.Sales_Booking__c,
                        Due_Date__c = sched.Due_Date__c,
                        Due_Amount__c = sched.FGR_Amount__c,
                        GL_Date__c = Date.today(),
                        Billing_Date__c = Date.today(),
                        Fixed_Guaranteed_Returns__c = fgr.Id,
                        Invoice_Category__c = 'Actual',
                        FGR_Payment_Schedule__c = sched.Id,
                        Sync_AP_Invoive_to_Oracle__c = true
                        //Transaction_Type__c = tpMapWithProjectIds.get(fgr.Project__c).Id
                    );
                    if(sched.Mode_Of_Payment__c == 'Against Unit') {
                        invoice.Mode_Of_Payment__c = 'Against Unit';
                    }
                    
                    invoicesToInsert.add(invoice);
                    System.debug('invoicesToInsert size @@-- in for loop '+invoicesToInsert.size());    
                    sched.Invoiced__c = true;
                    schedulesToUpdate.add(sched);
                    System.debug('invoicesToInsert size @@-- in for loop 2 '+invoicesToInsert.size());   
                }
            }
        }
        
        if(!invoicesToInsert.isEmpty()){
            insert invoicesToInsert;
            System.debug('invoicesToInsert inserted');
        }
      /*  if (!invoicesToInsert.isEmpty()) {
insert invoicesToInsert;

// Map<Id, Invoice__c> invoiceMap = new Map<Id, Invoice__c>();
// for (Invoice__c inv : invoicesToInsert) {
//     invoiceMap.put(inv.FGR_Payment_Schedule__c, inv);
// }

// for (FGR_Payment_Schedule__c sched : schedulesToUpdate) {
//     Invoice__c inv = invoiceMap.get(sched.Id);
//     if (inv != null) {
//         invoiceItemsToInsert.add(new Invoice_Item__c(
//             Invoice__c = inv.Id,
//             Due_Amount_Number__c = sched.FGR_Amount__c,
//             Description__c = 'FGR Installment #' + sched.Installment_No__c,
//             Item_Type__c = 'FGR Installment'
//         ));
//     }
// }
// if (!invoiceItemsToInsert.isEmpty()) {
//     insert invoiceItemsToInsert;
// } 
} */
        if (!schedulesToUpdate.isEmpty()) {
            update schedulesToUpdate;
        }
        if (!fgrToUpdatePOA.isEmpty()) {
            update fgrToUpdatePOA;
        }
        if (!tasksToCreate.isEmpty()) {
            insert tasksToCreate;
        }
    }
    
    global void finish(Database.BatchableContext bc) {
        
    }
}