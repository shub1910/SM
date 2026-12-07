global class TerminationEligibilityBatch implements Database.Batchable<SObject>, Database.Stateful, Schedulable  {
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        
          if (Test.isRunningTest()) {
        return Database.getQueryLocator(
            'SELECT Id, Sales_Booking__c, Account__c, Project_Completion__c,Paid_Amount_Excluding_VAT__c,'+
            'Outstanding_Installment_Amount__c,Overdue_Percentage__c,Paid_Percentage_Excluding_VAT__c,Balance_to_Pay_Installment__c,Overdue_Pecentage__c,' +
            'Internal_Completion__c,DLD_Fee_Number__c,Selling_Price_Number__c,Selling_Price_Inclusive_VAT__c,' +
            'Total_Outstanding__c,Total_Overdue_Percentage__c,Total_Paid_Amount_Including_Penalty__c,' +
            'Total_Paid_Percentage__c FROM Customer_Unit__c'
        );
    }
        
        Dynamic_SOQL_config__mdt cfg =
            [SELECT Id, DeveloperName, Query__c, Additional_ParamValues__c, Bypass_process__c
             FROM Dynamic_SOQL_config__mdt
             WHERE DeveloperName = 'TerminationEligibilityBatch'];
        
        if (cfg.Bypass_process__c) {
            return null;
        }
        
        // Parse map
        Map<String, String> paramMap = new Map<String, String>();
        if (!String.isBlank(cfg.Additional_ParamValues__c)) {
            for (String pair : cfg.Additional_ParamValues__c.split(',')) {
                List<String> kv = pair.split('=>');
                if (kv.size() == 2) {
                    paramMap.put(kv[0].trim(), kv[1].trim());
                }
            }
        }
        
        // Replace tokens
        String query = cfg.Query__c;
        for (String key : paramMap.keySet()) {
            query = query.replace(':' + key, paramMap.get(key));
        }
        
        System.debug('*** FINAL CUSTOMER UNIT QUERY');
        System.debug(query);
        
        return Database.getQueryLocator(query);
    }
    
    global void execute(Database.BatchableContext bc, List<Customer_Unit__c> scope) {
        
        try {
            system.debug('scope ' + scope);
            Set<Id> scopeIds = new Set<Id>();
            map<Id, Termination_notices__c> mapCuNotices = new map<Id, Termination_notices__c>();
            for (Customer_Unit__c cu : scope) {	
                scopeIds.add(cu.Id); 
                if(cu.Termination_notices__r.size() > 0) mapCuNotices.put(cu.Id, cu.Termination_notices__r[0]); 
                else  mapCuNotices.put(cu.Id, null);
            }
            
            String catAName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_A').getName(); // Gets the Label
            String catBName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_B').getName(); // Gets the Label
            String catCName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_C').getName(); // Gets the Label
            Map<String, String> categoryStatusMap = new Map<String, String>{
                catAName => 'Developer Notice Generated',
                    catBName => 'Default Notice Generated and sent',
                    catCName => 'Remedy Notice Generated and sent'
                    };   
            
            Map<String, Termination_Schema__c> schemaMap = new Map<String, Termination_Schema__c>();
            for (Termination_Schema__c ts : [
                SELECT Id, Name, Evaluation_Logic_Category_A__c, Evaluation_Logic_Category_B__c,
                Evaluation_Logic_Category_C__c,Record_Type_Name__c,Project_Completion__c,
                Overdue_Percentage__c,Completion__c,Completion_Paid__c,Booking_Date_Reservation_Date__c
                FROM Termination_Schema__c 
                
            ]) {
                schemaMap.put(ts.Record_Type_Name__c, ts);
            }
            
            system.debug('schemaMap ' + schemaMap);
            if(schemaMap.isEmpty()) {
                System.debug('No Termination Schema records found. Exiting batch execution.');
                return;
            }
            // Step 2: Build category condition map
            Map<String, String> categoryConditions = new Map<String, String>();
            for (Termination_Schema__c ts : schemaMap.values()) {
                if(ts.Record_Type_Name__c != 'Category C') {
                String condText = ts.Record_Type_Name__c == 'Category A' ? ts.Evaluation_Logic_Category_A__c : ts.Evaluation_Logic_Category_B__c;
                condText = TerminationSchemaUtils.replacePlaceholders(condText, TerminationSchemaUtils.buildSOQLPlaceholderMap(ts));
                categoryConditions.put(ts.Record_Type_Name__c, '(' + condText + ')');
                }
            }
            
            system.debug('categoryConditions ' + categoryConditions.keySet());
            Map<String, String> categoryQueryMap = new Map<String, String>();
            if (categoryConditions != null && !categoryConditions.isEmpty()) {
                for (String categoryName : categoryConditions.keySet()) {
                    
                    // Get condition safely
                    Boolean cond = categoryConditions.containsKey(categoryName);
                    if (!cond) {
                        // skip if no condition
                        continue;
                    }
                    
                    // Build final SOQL query dynamically
                    String queryString =
                        'SELECT Id' +
                        ' FROM Customer_Unit__c' +
                        ' WHERE ' + categoryConditions.get(categoryName) +
                        ' AND Id IN :scopeIds';
                    
                    // Put into the map
                    categoryQueryMap.put(categoryName, queryString);
                }
            }
              system.debug('categoryQueryMap ' + categoryQueryMap);
            if(categoryQueryMap.isEmpty()) {
                System.debug('No Termination found. Exiting batch execution.');
                return;
            } 
            
            List<Customer_Unit__c> catAUnits =  Database.query(categoryQueryMap.get(catAName));
            List<Customer_Unit__c> catBUnits =  Database.query(categoryQueryMap.get(catBName));
            system.debug('catAUnits ' + catAUnits + ' catBUnits ' + catBUnits);
                        
            // 4. Now check which CU belongs to A, B or C
            Set<Id> catAIds = new Set<Id>();
            for (Customer_Unit__c cu : catAUnits) catAIds.add(cu.Id);
              system.debug('catAUnits ' + catAUnits);
            Set<Id> catBIds = new Set<Id>();
            for (Customer_Unit__c cu : catBUnits) catBIds.add(cu.Id);
            system.debug('catBIds ' + catBIds);
            List<Termination_Notices__c> toInsert = new List<Termination_Notices__c>();

           // Termination_Schema__c schemaC = [Select id from Termination_Schema__c where Record_Type_Name__c = :catCName LIMIT 1];
          
             // 5. Assign category
            for (Customer_Unit__c cu : scope) {
                
                if (catAIds.contains(cu.Id) && ((mapCuNotices.get(cu.Id) != null && mapCuNotices.get(cu.Id).Record_Type_Name__c != 'Category A') || mapCuNotices.get(cu.Id) == null)) {
                    toInsert.add(createTermination(cu, schemaMap.get(catAName), categoryStatusMap));
                   
                } else if (catBIds.contains(cu.Id) && ((mapCuNotices.get(cu.Id) != null && mapCuNotices.get(cu.Id).Record_Type_Name__c != 'Category B') || mapCuNotices.get(cu.Id) == null)) {
                    toInsert.add(createTermination(cu, schemaMap.get(catBName), categoryStatusMap));
                   
                } else if (!catAIds.contains(cu.Id) && !catBIds.contains(cu.Id) && ((mapCuNotices.get(cu.Id) != null && mapCuNotices.get(cu.Id).Record_Type_Name__c != 'Category C') || mapCuNotices.get(cu.Id) == null)){
                    // Everything else is Category C 
                    toInsert.add(createTermination(cu, schemaMap.get(catCName), categoryStatusMap));
                }
                   
                
              /*  if (catAIds.contains(cu.Id)) {
                    toInsert.add(createTermination(cu, schemaMap.get(catAName), categoryStatusMap));
                   
                } else if (catBIds.contains(cu.Id) ) {
                    toInsert.add(createTermination(cu, schemaMap.get(catBName), categoryStatusMap));
                   
                } else {
                    // Everything else is Category C 
                    toInsert.add(createTermination(cu, schemaMap.get(catCName), categoryStatusMap));
                }*/
            }
            system.debug('toInsert ' + toInsert);
            // INSERT ALL
            // 
            if (!toInsert.isEmpty()) {
                
              List<Exception__c> partialErrors = new List<Exception__c>();
              Database.SaveResult[] results = Database.insert(toInsert, false);
    
                for (Database.SaveResult sr : results) {
                    if (!sr.isSuccess()) {
                        for(Database.Error err : sr.getErrors()) {
                            // Create a log record for each failed termination notice/milestone
                            Exception__c ex = new Exception__c();
                            ex.Class_Name__c = 'TerminationEligibilityBatch';
                            ex.Method_Name__c = 'execute_partial_insert';
                            ex.Message__c = 'Fields: ' + err.getFields() + ' | Message: ' + err.getMessage();
                            partialErrors.add(ex);
                        }
                    }
                }
                
                // Insert partial errors if any occurred
                if(!partialErrors.isEmpty()) {
                    insert partialErrors;
                }

 }
          
        } catch (Exception e) {
            string error = 'Error in batch execution: ' + e.getMessage() + '\n' + e.getStackTraceString()+e.getLineNumber();
           // system.debug(LoggingLevel.DEBUG, error); 
            Exception__c excepRec = new Exception__c();
            excepRec.Class_Name__c='TerminationEligibilityBatch';
            excepRec.Method_Name__c='execute';
            excepRec.Message__c = error;
            insert excepRec;
            // Optionally, add error logging or send email notification here
        }
    }
    
    /**
* Helper method to create Termination__c records
* for a given list of Customer_Unit__c and Schema record.
*/
    private Termination_Notices__c createTermination(Customer_Unit__c customerUnit, Termination_Schema__c schema,  Map<String, String> categoryStatusMap) {
        
        return new Termination_Notices__c(
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = customerUnit.Sales_Booking__c,
            Account__c = customerUnit.Account__c,
            Termination_Schema__c = schema.id,
            Installment_Overdue_Amount__c = customerUnit.Balance_to_Pay_Installment__c != null?customerUnit.Balance_to_Pay_Installment__c:0,
            Installment_Overdue_Percentage__c = customerUnit.Overdue_Pecentage__c != null?customerUnit.Overdue_Pecentage__c:0,
            Paid_Amount__c = customerUnit.Paid_Amount_Excluding_VAT__c != null?customerUnit.Paid_Amount_Excluding_VAT__c:0,
            Overdue_Amount__c = customerUnit.Outstanding_Installment_Amount__c != null?customerUnit.Outstanding_Installment_Amount__c:0,
            Overdue_Percent__c = customerUnit.Overdue_Percentage__c != null?customerUnit.Overdue_Percentage__c:0,
            Paid_Percentage_Excluding_VAT__c = customerUnit.Paid_Percentage_Excluding_VAT__c != null?customerUnit.Paid_Percentage_Excluding_VAT__c:0,
            Const_Completion_Percentage__c = customerUnit.Project_Completion__c != null?customerUnit.Project_Completion__c:0,
            Samana_Completion__c = customerUnit.Internal_Completion__c != null?customerUnit.Internal_Completion__c:0,
            DLD_Claimed_Amount__c = customerUnit.DLD_Fee_Number__c != null?customerUnit.DLD_Fee_Number__c:0,
            Termination_Status__c = (categoryStatusMap != null && !categoryStatusMap.isEmpty())?categoryStatusMap.get(schema.Record_Type_Name__c):'',
            Selling_Price_Exclusive_VAT__c = customerUnit.Selling_Price_Number__c != null?customerUnit.Selling_Price_Number__c:0,
            Selling_Price_Inclusive_VAT__c = customerUnit.Selling_Price_Inclusive_VAT__c != null?customerUnit.Selling_Price_Inclusive_VAT__c:0,
            Total_Overdue_Amount__c = customerUnit.Total_Outstanding__c != null?customerUnit.Total_Outstanding__c:0,
            Total_Overdue_Percentage__c = customerUnit.Total_Overdue_Percentage__c != null?customerUnit.Total_Overdue_Percentage__c:0,
            Total_Paid_Amount__c = customerUnit.Total_Paid_Amount_Including_Penalty__c != null?customerUnit.Total_Paid_Amount_Including_Penalty__c:0,
            Total_Paid_Percentage__c = customerUnit.Total_Paid_Percentage__c != null?customerUnit.Total_Paid_Percentage__c:0
        );
    }
     
    global void finish(Database.BatchableContext bc) {
    }
    
      global void execute(SchedulableContext sc) {
        TerminationEligibilityBatch batchJob = new TerminationEligibilityBatch();
        Database.executeBatch(batchJob, 10);
        System.debug(LoggingLevel.INFO, 'TerminationEligibilityBatch scheduled job started at: ' + DateTime.now());
    }
    
    
}