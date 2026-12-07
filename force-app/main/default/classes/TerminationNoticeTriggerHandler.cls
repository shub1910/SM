public class TerminationNoticeTriggerHandler {
    
    public static void handleAfterInsert(List<Termination_Notices__c> newList) {
        List<Termination_Milestone__c> milestonesToInsert = new List<Termination_Milestone__c>();
        Map<Id, Termination_Schema__c> schemaMap = new Map<Id, Termination_Schema__c>();
        Map<Id, Customer_Unit__c> cuUpdates = new Map<Id, Customer_Unit__c>();
        Map<Id, Termination_Notices__c> tnUpdates = new Map<Id, Termination_Notices__c>();
        //String terminationQueue =[SELECT Id,DeveloperName FROM Group where DeveloperName = 'Termination_Queue' Limit 1].Id;        
        
        try {
            String catAName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_A').getName(); // Gets the Label
            String catBName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_B').getName(); // Gets the Label
            String catCName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_C').getName(); // Gets the Label            
            
            Map<String, Termination_Milestone_Mapping__mdt> transMap = new Map<String, Termination_Milestone_Mapping__mdt>();
            Map<String, Termination_Milestone_Mapping__mdt> catInitialStageMap = new Map<String, Termination_Milestone_Mapping__mdt>();
            Map<String, Set<Id>> categoryToTNIds = new Map<String, Set<Id>>();
            Map<Id, String> customerUnitIdToCategoryMap = new Map<Id, String>(); // Added Map to track category per CU
            
            Map<Id, Termination_Notices__c> unitToTerB = new  Map<Id, Termination_Notices__c>();
            Map<Id, Termination_Notices__c> unitToTerA = new  Map<Id, Termination_Notices__c>();
            Map<Id, Termination_Notices__c> unitToTerC = new  Map<Id, Termination_Notices__c>();
            
            TerminationNoticeTriggerHandler.closePreviousNotices(newList);
            
            for (Termination_Milestone_Mapping__mdt mt : [
                SELECT Current_Stage__c, Next_Stage__c, Next_Date_Required__c, Owner_Queue__c,Initial_Stage__c,Label,
                Termination_Status__c
                FROM Termination_Milestone_Mapping__mdt
            ]) {
                transMap.put(mt.Current_Stage__c, mt);
                if(mt.Initial_Stage__c == true) {
                    catInitialStageMap.put(mt.Label,mt);                    
                }
            }
            system.debug('stage ' +catInitialStageMap );
            
            // Collect queue names to fetch in SOQL
            Set<String> queueDevNames = new Set<String>();
            for (Termination_Milestone_Mapping__mdt md : transMap.values()) {
                if (md.Owner_Queue__c != null) {
                    queueDevNames.add(md.Owner_Queue__c);
                }
            }
            
            // Query queues once
            Map<String, Id> queueMap = new Map<String, Id>();
            if (!queueDevNames.isEmpty()) {
                for (Group g : [
                    SELECT Id, DeveloperName FROM Group
                    WHERE DeveloperName IN :queueDevNames
                ]) {
                    queueMap.put(g.DeveloperName, g.Id);
                }
            }
            
            // Loop through inserted notices
            List<CreateInvoiceController.OtherChargeWrapper> dldInvoicesToCreate = new List<CreateInvoiceController.OtherChargeWrapper>();
            List<Termination_Notices__c> noticesToUpdateDLDFlag = new List<Termination_Notices__c>();

            for (Termination_Notices__c tn : newList) {
                if (tn.DLD_Procedure_Number__c != null && tn.DLD_Submission_Procedure_Date__c != null && tn.DLD_Invoice_Created__c == false) {
                    CreateInvoiceController.OtherChargeWrapper ocWrapper = new CreateInvoiceController.OtherChargeWrapper();
                    ocWrapper.customerUnitId = tn.Customer_Unit__c;
                    ocWrapper.chargeType = 'DLD Term Invoice';
                    ocWrapper.category = 'Actual';
                    ocWrapper.description = 'DLD Term Invoice';
                    dldInvoicesToCreate.add(ocWrapper);
                    
                    noticesToUpdateDLDFlag.add(new Termination_Notices__c(Id = tn.Id, DLD_Invoice_Created__c = true));
                }

                if (tn.Termination_Schema__c == null) continue;
                
                if(tn.Record_Type_Name__c == catBName) {
                    unitToTerB.put(tn.Customer_Unit__c,tn);                    
                }
                
                else if(tn.Record_Type_Name__c == catAName) {
                    unitToTerA.put(tn.Customer_Unit__c,tn);                    
                }
                
                else if(tn.Record_Type_Name__c == catCName) {
                    unitToTerC.put(tn.Customer_Unit__c,tn);                    
                }
                
                customerUnitIdToCategoryMap.put(tn.Customer_Unit__c, tn.Record_Type_Name__c);
                
                system.debug('transMap ' +transMap );
                if(transMap.isEmpty()) {
                    System.debug('Metadata empty:');
                    continue;
                }
                string schemaRec = tn.Record_Type_Name__c;
                system.debug('schemaRec ' + schemaRec);
                
                String taskName = '';
                string nextStage = '';
                taskName = (!catInitialStageMap.isEmpty() && catInitialStageMap.containsKey(schemaRec))?catInitialStageMap.get(schemaRec).Current_Stage__c:'';
                system.debug('taskName ' + taskName);
                Termination_Milestone_Mapping__mdt md = transMap.containsKey(taskName) && transMap.get(taskName) != null? transMap.get(taskName):null;
                system.debug('milestone data ' + md );
                if(md == null){
                    continue;
                }
                
                // Initialize set if not present
                if (!categoryToTNIds.containsKey(tn.Record_Type_Name__c)) {
                    categoryToTNIds.put(tn.Record_Type_Name__c, new Set<Id>());
                }
                
                categoryToTNIds.get(tn.Record_Type_Name__c).add(tn.Customer_Unit__c);
                
                string ownerId = md.Owner_Queue__c != null && queueMap.containsKey(md.Owner_Queue__c)? queueMap.get(md.Owner_Queue__c) :UserInfo.getUserId();                
                
                milestonesToInsert.add(new Termination_Milestone__c(
                    Termination_Notice__c = tn.Id,
                    Name = taskName,
                    Status__c = 'Open',
                    OwnerId = ownerId,
                    Next_Stage__c = md.Next_Stage__c != null? md.Next_Stage__c:'',
                    Next_Stage_Date__c = md.Next_Date_Required__c == true? Date.today().addDays(30):null // 30 days from today
                ));
                
                /* Prepare Customer Unit update */
                if (tn.Customer_Unit__c != null) {
                    Customer_Unit__c cu = new Customer_Unit__c(
                        Id = tn.Customer_Unit__c,
                        Termination_Status__c = tn.Termination_Status__c,
                        Termination_Active__c = true, 
                        sent__c = false
                    );
                    cuUpdates.put(cu.Id, cu);
                }
            }
            
            if (!milestonesToInsert.isEmpty()) {
                insert milestonesToInsert;
            }
            
            if (!cuUpdates.isEmpty()) {
                update cuUpdates.values();
            }
            
            if (!dldInvoicesToCreate.isEmpty()) {
                CreateInvoiceController.invoiceCreationForOtherCharges(dldInvoicesToCreate);
            }
            
            if (!noticesToUpdateDLDFlag.isEmpty()) {
                update noticesToUpdateDLDFlag;
            }
            
             // NEW LOGIC TO UPDATE DLD FLAG FOR CATEGORY A NOTICES
            // **********************************************************
            Set<Id> cuIdsToUpdateDLD = customerUnitIdToCategoryMap.keySet();
           /* for(Id cuId : customerUnitIdToCategoryMap.keySet()) {
                if(customerUnitIdToCategoryMap.get(cuId) == catAName) {
                    cuIdsToUpdateDLD.add(cuId);
                }
            }*/
            
            if(!cuIdsToUpdateDLD.isEmpty()) {

                // Query sales bookings linked to these customer units
                List<Customer_Unit__c> unitsWithSalesBookings = [
                    SELECT Id, Sales_Booking__c 
                    FROM Customer_Unit__c 
                    WHERE Id IN :cuIdsToUpdateDLD AND Sales_Booking__c != null
                ];
                
                if(!unitsWithSalesBookings.isEmpty()) {
                    // Map to hold Sales Booking updates to avoid duplicates
                    Map<Id, Sales_Booking__c> sbUpdatesMap = new Map<Id, Sales_Booking__c>();
                    
                    for(Customer_Unit__c cu : unitsWithSalesBookings) {
                        String category = customerUnitIdToCategoryMap.get(cu.Id);
                        
                        // Initialize the record if it doesn't exist in our update map yet
                        if(!sbUpdatesMap.containsKey(cu.Sales_Booking__c)) {
                            sbUpdatesMap.put(cu.Sales_Booking__c, new Sales_Booking__c(
                                Id = cu.Sales_Booking__c,
                                No_LPF_Waiver__c = true // Apply to ALL categories (A, B, C)
                            ));
                        }
                        
                        // Specifically check for Category A to set the DLD Flag
                        if(category == catAName) {
                            sbUpdatesMap.get(cu.Sales_Booking__c).DLD_Termination_Flag__c = true;
                        }
                    }
                    
                    // 2. Perform the update
                    if(!sbUpdatesMap.isEmpty()) {
                        update sbUpdatesMap.values();
                    }
                }
            }
                       
            if (!unitToTerA.isEmpty() || !unitToTerB.isEmpty() || !unitToTerC.isEmpty()) {
                
                // Instantiate the single Manager Job
                TerminationNoticeManagerQueueable managerJob = new TerminationNoticeManagerQueueable(
                    unitToTerA.keySet(), 
                    unitToTerB, 
                    unitToTerC.keySet()
                );
                
                // ONLY ONE ENQUEUE CALL PER TRANSACTION
                System.enqueueJob(managerJob);
            }
        }
        catch (Exception e) {
            string error = 'Error in batch execution: ' + e.getMessage() + '\n' + e.getStackTraceString()+e.getLineNumber();
            // system.debug(LoggingLevel.DEBUG, error); 
            Exception__c excepRec = new Exception__c();
            excepRec.Class_Name__c='TerminationNoticeTriggerHandler';
            excepRec.Method_Name__c='handleAfterInsert';
            excepRec.Message__c = error;
            insert excepRec;
        }
    }
    
    public static void handleBeforeUpdate(List<Termination_Notices__c> newList, Map<Id, Termination_Notices__c> oldMap) {
        Set<Id> customerUnitIds = new Set<Id>();
        Set<String> recordTypeNames = new Set<String>();
        Map<Id, Termination_Notices__c> terminatingRecords = new Map<Id, Termination_Notices__c>();
        
         system.debug('--newList ' +newList);
        for (Termination_Notices__c loopvar : newList) {
            Termination_Notices__c oldTn = oldMap.get(loopvar.Id);

            if ( loopvar.Termination_Status__c == 'Terminated' && oldTn.Termination_Status__c != 'Terminated' &&
                loopvar.Customer_unit__c != null && loopvar.Record_Type_Name__c != null ) {
                customerUnitIds.add(loopvar.Customer_unit__c);
                recordTypeNames.add(loopvar.Record_Type_Name__c);
                terminatingRecords.put(loopvar.Id, loopvar);
            }
        }
        
        if (terminatingRecords.isEmpty()) return;

        List<Termination_Notices__c> existingNotices = [
            SELECT Id, Name, Customer_unit__c, Record_Type_Name__c, CreatedDate
            FROM Termination_Notices__c
            WHERE Customer_unit__c IN :customerUnitIds
            AND Record_Type_Name__c IN :recordTypeNames
            AND Termination_Status__c NOT IN ('Terminated')
            AND Id NOT IN :terminatingRecords.keySet()
        ];
        
        system.debug('--existingNotices ' +existingNotices);
        
        for (Termination_Notices__c loopvar : terminatingRecords.values()) {
            for (Termination_Notices__c existingTn : existingNotices) {
                if (
                    existingTn.Customer_unit__c == loopvar.Customer_unit__c && existingTn.Record_Type_Name__c == loopvar.Record_Type_Name__c && existingTn.CreatedDate < loopvar.CreatedDate
                ) {
                    loopvar.addError( 'Please terminate the older notice first for same Category' + existingTn.Name);
                    break;
                }
            }
        }
    }
    
    public static void handleAfterUpdate(List<Termination_Notices__c> newList, Map<Id, Termination_Notices__c> oldMap) {
        List<CreateInvoiceController.OtherChargeWrapper> dldInvoicesToCreate = new List<CreateInvoiceController.OtherChargeWrapper>();
        List<Termination_Notices__c> noticesToUpdateDLDFlag = new List<Termination_Notices__c>();
        
        for (Termination_Notices__c tn : newList) {
            Termination_Notices__c oldTn = oldMap.get(tn.Id);
            if (tn.DLD_Procedure_Number__c != null && tn.DLD_Submission_Procedure_Date__c != null &&
                (tn.DLD_Procedure_Number__c != oldTn.DLD_Procedure_Number__c || tn.DLD_Submission_Procedure_Date__c != oldTn.DLD_Submission_Procedure_Date__c) &&
                tn.DLD_Invoice_Created__c == false) {
                CreateInvoiceController.OtherChargeWrapper ocWrapper = new CreateInvoiceController.OtherChargeWrapper();
                ocWrapper.customerUnitId = tn.Customer_Unit__c;
                ocWrapper.chargeType = 'DLD Term Invoice';
                ocWrapper.category = 'Actual';
                ocWrapper.description = 'DLD Term Invoice'; 
                ocWrapper.terminationNoticeId = oldTn.Id;
                dldInvoicesToCreate.add(ocWrapper);
                
                noticesToUpdateDLDFlag.add(new Termination_Notices__c(Id = tn.Id, DLD_Invoice_Created__c = true));
            }
        }
        
        if (!dldInvoicesToCreate.isEmpty()) {
            CreateInvoiceController.invoiceCreationForOtherCharges(dldInvoicesToCreate);
        }
        
        if (!noticesToUpdateDLDFlag.isEmpty()) {
            update noticesToUpdateDLDFlag;
        }
    }
    
    public static void closePreviousNotices(List<Termination_notices__c> newNotices) {

        Set<Id> customerUnitIds = new Set<Id>();
        Map<Id, String> newNoticeCategoryByCustomer = new Map<Id, String>();

        for (Termination_notices__c loopvar : newNotices) {
            if (loopvar.Customer_unit__c != null && loopvar.Termination_Schema__c != null) {
                customerUnitIds.add(loopvar.Customer_unit__c);
                newNoticeCategoryByCustomer.put(loopvar.Customer_unit__c, loopvar.Termination_Schema__c);
            }
        }
        system.debug('--customerUnitIds : ' +customerUnitIds);
        system.debug('--newNoticeCategoryByCustomer : ' +newNoticeCategoryByCustomer);

        if (customerUnitIds.isEmpty()) return;

        List<Termination_notices__c> activeNotices = [
            SELECT Id, Customer_unit__c, Termination_Schema__c, Termination_Status__c, Record_Type_Name__c
            FROM Termination_notices__c
            WHERE Customer_unit__c IN :customerUnitIds
            AND Termination_Status__c NOT IN ('Default Notice Closed', 'Remedy Notice Closed', 'Terminated', 'Closed - NCC')
        ];
        
        system.debug('--activeNotices : ' +activeNotices);
        
        List<Termination_notices__c> noticesToClose = new List<Termination_notices__c>();
        List<Customer_unit__c> cuToClose = new List<Customer_unit__c>();

        for (Termination_notices__c oldNotice : activeNotices) {
            String newCategory = newNoticeCategoryByCustomer.get(oldNotice.Customer_unit__c);

            if (newCategory != null && oldNotice.Termination_Schema__c != newCategory && oldNotice.Record_Type_Name__c != 'Category A') {
                oldNotice.Termination_Status__c = 'Closed - NCC';
                noticesToClose.add(oldNotice);
                
                Customer_unit__c cu = new Customer_unit__c(Id=oldNotice.Customer_unit__c);
                cu.Termination_Status__c = 'Closed - NCC';
                cuToClose.add(cu);
            }
        }
    
        if (!noticesToClose.isEmpty()) {
            update noticesToClose;
            system.debug('--noticesToClose : ' +noticesToClose);
            closeMilestones(noticesToClose);
        }
        
        if (!cuToClose.isEmpty()) {
            update cuToClose;
        }
    }

    private static void closeMilestones(List<Termination_notices__c> closedNotices) {

        Set<Id> noticeIds = new Set<Id>();
        for (Termination_notices__c tn : closedNotices) {
            noticeIds.add(tn.Id);
        }

        List<Termination_milestone__c> milestones = [
            SELECT Id, Status__c
            FROM Termination_milestone__c
            WHERE Termination_notice__c IN :noticeIds
            AND Status__c NOT IN ('Completed', 'Closed - NCC')
        ];

        for (Termination_milestone__c loopvar : milestones) {
            loopvar.Status__c = 'Closed - NCC';
        }

        if (!milestones.isEmpty()) {
            update milestones;
            system.debug('--milestones : ' +milestones);
        }
    }
}