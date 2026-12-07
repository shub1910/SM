@RestResource(urlMapping='/syncCommissionDetail/')
global class CommissionDetailAPI {

    @HttpPost
    global static void updateCommissionDetail() {

        List<Exception__c> logList = new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        String receivedPayload;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<Commission_Detail__c> toUpdateList = new List<Commission_Detail__c>();
        List<CommissionPayable__c> payablesToInsert = new List<CommissionPayable__c>();
        List<CommissionPayable__c> payablesToUpdate = new List<CommissionPayable__c>();
        List<Task> tasksToInsert = new List<Task>();

        try {
            List<RequestWrapper> requestDataList = (List<RequestWrapper>) JSON.deserialize(req.requestBody.toString(), List<RequestWrapper>.class);
            receivedPayload = req.requestBody.toString();

            if (requestDataList != null && !requestDataList.isEmpty()) {
                Set<Id> commissionIds = new Set<Id>();

                for (RequestWrapper bodyData : requestDataList) {
                    if (!String.isBlank(bodyData.commissionDetailId)) {
                        commissionIds.add(bodyData.commissionDetailId);
                    }
                }

                // Verify that records exist in Salesforce before attempting to update them
                Map<Id, Commission_Detail__c> existingRecordsMap = new Map<Id, Commission_Detail__c>([
                    SELECT Id, 
                    		Customer_Unit__r.Furniture_Package__c, Customer_Unit__r.Furniture_Pack__c,
                    		Customer_Unit__r.Furniture_Package__r.Price_After_Discount__c, Customer_Unit__r.Furniture_Package_Paid_Amount__c,
                    		Sales_Booking__c, Sales_Booking__r.OQOOD_Registration_Date__c, Sales_Booking__r.Agency__c,
                    		Prop_Consultant__c, Prop_Consultant__r.Termination_Date__c, 
                    		Property_Consultant_2__c, Property_Consultant_2__r.Termination_Date__c,
                    		Property_Consultant_3__c, Property_Consultant_3__r.Termination_Date__c,
                    		Sales_Director_User__c, Sales_Director_User__r.Termination_Date__c, 
                    		Sales_VP__c, Sales_VP__r.Termination_Date__c,
                     		Chief_Sales_Officer__c, Chief_Sales_Officer__r.Termination_Date__c,
                    		PV_Agent_User__c, PV_Agent_User__r.Termination_Date__c,
                    		PVA_Manager_User__c, PVA_Manager_User__r.Termination_Date__c,
                    		PV_HOD_User__c, PV_HOD_User__r.Termination_Date__c, 
                    		TS_Agent_User__c, TS_Agent_User__r.Termination_Date__c,
                            TSA_Manager_User__c, TSA_Manager_User__r.Termination_Date__c,
                    		(	
                                SELECT 
                             		Id, Is_Active__c 
                             	FROM Commission_Payables__r
                            ) 
                    FROM Commission_Detail__c 
                    WHERE Id IN :commissionIds
                ]);

                for (RequestWrapper bodyData : requestDataList) {

                    if (String.isBlank(bodyData.commissionDetailId)) {
                        responseList.add(new ResponseWrapper('Failure', 400, 'Commission Detail Id is missing.', null));
                        continue;
                    }

                    if (!existingRecordsMap.containsKey(bodyData.commissionDetailId)) {
                        responseList.add(new ResponseWrapper('Failure', 400, 'Commission Detail not found for Id : ' + bodyData.commissionDetailId, bodyData.commissionDetailId));
                        continue;
                    }
                    
                    Commission_Detail__c existingRec = existingRecordsMap.get(bodyData.commissionDetailId);
                    Commission_Detail__c commDetailToUpdate;
                    
                    if(bodyData.status == 'APPROVED') {
                        CommissionPayable__c cp = new CommissionPayable__c(Is_Active__c = true, CommissionDetail__c = bodyData.commissionDetailId, Commission_Amount__c = 0, CRE_JSON_Response__c = JSON.serialize(bodyData));
                        payablesToInsert.add(cp);
                        
                        tasksToInsert.add(buildTaskForCommissionDetail(bodyData.commissionDetailId));
                        
                        for(CommissionPayable__c payable: existingRec.Commission_Payables__r) {
                            payable.Is_Active__c = false;
                            payablesToUpdate.add(payable);
                        }
    
                        // Instantiate a parent record to update with the fields coming from the payables list
                        commDetailToUpdate = new Commission_Detail__c(Id = bodyData.commissionDetailId, Status__c = 'Pending Sales Admin Review', Response_Message__c = bodyData.description, CRE_JSON_Response__c = JSON.serialize(bodyData));
                        
                        if (bodyData.payables != null) {
                            for (Payables incomingPayable : bodyData.payables) {
                                if(existingRec.Sales_Booking__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c == null) {
                                    continue;
                                }
                                
                                Decimal bonusAmount = 0;
                                Decimal deductionAmount = 0;
                                
                                if (incomingPayable.adjustment != null && !incomingPayable.adjustment.isEmpty()) {
                                    for (Adjustment adj : incomingPayable.adjustment) {
                                        if (adj != null && adj.type == 'Bonus') {
                                            bonusAmount += adj.amount != null ? adj.amount : 0;
                                        }

                                        if (adj != null && adj.type == 'Deduction') {
                                            deductionAmount += adj.amount != null ? adj.amount : 0;
                                        }
                                    }
                                }
                                
                                if ((existingRec.Sales_Booking__r.Agency__c != null && incomingPayable.supplierType == 'PC_WB') 
    									|| (existingRec.Sales_Booking__r.Agency__c == null && incomingPayable.supplierType == 'PC_WOB')) {
                                    Boolean isPC1Eligible = existingRec.Prop_Consultant__c != null && (existingRec.Prop_Consultant__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.Prop_Consultant__r.Termination_Date__c);
                                    Boolean isPC2Eligible = existingRec.Property_Consultant_2__c != null && (existingRec.Property_Consultant_2__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.Property_Consultant_2__r.Termination_Date__c);
                                    Boolean isPC3Eligible = existingRec.Property_Consultant_3__c != null && (existingRec.Property_Consultant_3__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.Property_Consultant_3__r.Termination_Date__c);

                                    Integer pcCount = 0;
                                    if (isPC1Eligible) pcCount++;
                                    if (isPC2Eligible) pcCount++;
                                    if (isPC3Eligible) pcCount++;
                                    
                                    if (pcCount > 0) {
                                        
                                        if (isPC1Eligible) {
                                            commDetailToUpdate.PC_Commission__c = incomingPayable.commissionAmount/pcCount;
                                            commDetailToUpdate.Property_Consultant__c = incomingPayable.commissionPercent/pcCount;
                                            if(isFurnitureAmountPaid(existingRec)) { commDetailToUpdate.PC_1_Bonus_Amount_1__c = bonusAmount > 0 ? bonusAmount/pcCount : null; }
                                            commDetailToUpdate.PC_1_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount/pcCount : null;
                                        }
                                        
                                        if (isPC2Eligible) {
                                            commDetailToUpdate.Property_Consultant_2_Amount__c = incomingPayable.commissionAmount/pcCount;
                                            if(isFurnitureAmountPaid(existingRec)) { commDetailToUpdate.PC_2_Bonus_Amount_1__c = bonusAmount > 0 ? bonusAmount/pcCount : null; }
                                            commDetailToUpdate.PC_2_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount/pcCount : null;
                                        }
                                        
                                        if (isPC3Eligible) {
                                            commDetailToUpdate.Property_Consultant_3_Amount__c = incomingPayable.commissionAmount/pcCount;
                                            if(isFurnitureAmountPaid(existingRec)) { commDetailToUpdate.PC_3_Bonus_Amount_1__c = bonusAmount > 0 ? bonusAmount/pcCount : null; }
                                            commDetailToUpdate.PC_3_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount/pcCount : null;
                                        }
                                    }
                                } 
                                // Map SD values directly onto the parent fields
                                else if (incomingPayable.supplierType == 'SD' && existingRec.Sales_Director_User__c != null && (existingRec.Sales_Director_User__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.Sales_Director_User__r.Termination_Date__c)) {
                                    commDetailToUpdate.Sales_Director_Amount__c = incomingPayable.commissionAmount;
                                    commDetailToUpdate.Sales_Director__c = incomingPayable.commissionPercent;
                                    commDetailToUpdate.Sales_Director_1_Bonus_Amount_1__c = bonusAmount > 0 ? bonusAmount : null;
                                    commDetailToUpdate.Sales_Director_1_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount : null;
                                    
                                } else if (incomingPayable.supplierType == 'VP' && existingRec.Sales_VP__c != null && (existingRec.Sales_VP__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.Sales_VP__r.Termination_Date__c)) {
                                    commDetailToUpdate.VP_of_Sales_Amount__c = incomingPayable.commissionAmount;
                                    commDetailToUpdate.VP_of_Sales__c = incomingPayable.commissionPercent;
                                    commDetailToUpdate.Sales_VP_1_Bonus_Amount_1__c = bonusAmount > 0 ? bonusAmount : null;
                                    commDetailToUpdate.Sales_VP_1_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount : null;
                                    
                                } else if (incomingPayable.supplierType == 'CSO' && existingRec.Chief_Sales_Officer__c != null && (existingRec.Chief_Sales_Officer__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.Chief_Sales_Officer__r.Termination_Date__c)) {
                                    commDetailToUpdate.CSO_Commission_Amount__c = incomingPayable.commissionAmount;
                                    commDetailToUpdate.CSO_Commission__c = incomingPayable.commissionPercent;
                                    commDetailToUpdate.CSO_Bonus_Amount_1__c = bonusAmount > 0 ? bonusAmount : null;
                                    commDetailToUpdate.CSO_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount : null;
                                    
                                } else if (incomingPayable.supplierType == 'PROMO_A' && existingRec.PV_Agent_User__c != null && (existingRec.PV_Agent_User__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.PV_Agent_User__r.Termination_Date__c)) {
                                    commDetailToUpdate.PV_Agent_Commission_Amount__c = incomingPayable.commissionAmount;
                                    commDetailToUpdate.PV_Agent_Commission_Percent__c = incomingPayable.commissionPercent;
                                    commDetailToUpdate.PV_Agent_Bonus_Amount__c = bonusAmount > 0 ? bonusAmount : null;
                                    commDetailToUpdate.PV_Agent_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount : null;
                                    
                                } else if (incomingPayable.supplierType == 'PROMO_M' && existingRec.PVA_Manager_User__c != null && (existingRec.PVA_Manager_User__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.PVA_Manager_User__r.Termination_Date__c)) {
                                    commDetailToUpdate.PVA_Manager_Commission_Amount__c = incomingPayable.commissionAmount;
                                    commDetailToUpdate.PVA_Manager_Commission_Percent__c = incomingPayable.commissionPercent;
                                    commDetailToUpdate.PVA_Manager_Bonus_Amount__c = bonusAmount > 0 ? bonusAmount : null;
                                    commDetailToUpdate.PVA_Manager_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount : null;
                                    
                                } else if (incomingPayable.supplierType == 'PROMO_H' && existingRec.PV_HOD_User__c != null && (existingRec.PV_HOD_User__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.PV_HOD_User__r.Termination_Date__c)) {
                                    commDetailToUpdate.PV_HOD_Commission_Amount__c = incomingPayable.commissionAmount;
                                    commDetailToUpdate.PV_HOD_Commission_Percent__c = incomingPayable.commissionPercent;
                                    commDetailToUpdate.PV_HOD_Bonus_Amount__c = bonusAmount > 0 ? bonusAmount : null;
                                    commDetailToUpdate.PV_HOD_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount : null;
                                    
                                } else if (incomingPayable.supplierType == 'TELE_A' && existingRec.TS_Agent_User__c != null && (existingRec.TS_Agent_User__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.TS_Agent_User__r.Termination_Date__c)) {
                                    commDetailToUpdate.TS_Agent_Commission_Amount__c = incomingPayable.commissionAmount;
                                    commDetailToUpdate.TS_Agent_Commission_Percent__c = incomingPayable.commissionPercent;
                                    commDetailToUpdate.TS_Agent_Bonus_Amount__c = bonusAmount > 0 ? bonusAmount : null;
                                    commDetailToUpdate.TS_Agent_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount : null;
                                    
                                } else if (incomingPayable.supplierType == 'TELE_M' && existingRec.TSA_Manager_User__c != null && (existingRec.TSA_Manager_User__r.Termination_Date__c == null || existingRec.Sales_Booking__r.OQOOD_Registration_Date__c <= existingRec.TSA_Manager_User__r.Termination_Date__c)) {
                                    commDetailToUpdate.TSA_Manager_Commission_Amount__c = incomingPayable.commissionAmount;
                                    commDetailToUpdate.TSA_Manager_Commission_Percent__c = incomingPayable.commissionPercent;
                                    commDetailToUpdate.TSA_Manager_Bonus_Amount__c = bonusAmount > 0 ? bonusAmount : null;
                                    commDetailToUpdate.TSA_Manager_Deduction_Amount__c = deductionAmount > 0 ? deductionAmount : null;
                                    
                                } 
                            }
                        }
                        
                    } else {
                         commDetailToUpdate = new Commission_Detail__c(Id = bodyData.commissionDetailId, Status__c = 'Rejected', Response_Message__c = bodyData.description);
                    }

                    toUpdateList.add(commDetailToUpdate);
                    responseList.add(new ResponseWrapper('Success', 200, 'Commission Detail processed successfully.', bodyData.commissionDetailId));
                    logList.add(
                        Logger.createIntegrationLog('INTEGRATION', receivedPayload, JSON.serialize(responseList), 'Integration Inbound', bodyData.commissionDetailId, 'CommissionDetailAPI', 'updateCommissionDetail', 'Success', false )
                    );
                }

                // DML operation to update the modified parent records
                if (!toUpdateList.isEmpty()) {
                    Database.update(toUpdateList, false);
                }
                
                if (!payablesToInsert.isEmpty()) {
                    System.debug(payablesToInsert);
                    Database.SaveResult[] results = Database.insert(payablesToInsert, false);

					for (Integer i = 0; i < results.size(); i++) {
    					if (!results[i].isSuccess()) {

        					for (Database.Error err : results[i].getErrors()) {

                                System.debug(
                                    'Failed to insert Payable. ' +
                                    'Record Index: ' + i +
                                    ', StatusCode: ' + err.getStatusCode() +
                                    ', Message: ' + err.getMessage()
                                );
                            }
                        }
                    }
                            
                }
                
                if(!tasksToInsert.isEmpty()) {
                    Database.SaveResult[] results = Database.insert(tasksToInsert, false);

					for (Integer i = 0; i < results.size(); i++) {
    					if (!results[i].isSuccess()) {
                            for (Database.Error err : results[i].getErrors()) {
                                System.debug('Failed to insert task. ' + 'Record Index: ' + i + ', StatusCode: ' + err.getStatusCode() + ', Message: ' + err.getMessage());
                            }
                        }
                    }
                }
                
                if (!payablesToUpdate.isEmpty()) {
                    Database.update(payablesToUpdate, false);
                }

            } else {
                responseList.add(new ResponseWrapper('Failure', 400, 'Request body is blank or empty.', null));
                throw new AuraHandledException('Request body is blank or empty.');
            }

        } catch (Exception ex) {
            responseList.add(new ResponseWrapper('Failure', 400, ex.getMessage(), null));
            logList.add(Logger.createIntegrationExceptionLog('Exception', ex, 'Integration Exception', null, 'receivedPayload', JSON.serialize(responseList)));

        } finally {
            if (!logList.isEmpty()) {
                insert logList;
            }

            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
    }
    
     public static Boolean isFurnitureAmountPaid(Commission_Detail__c cd) {
        return cd.Customer_Unit__r.Furniture_Package__c != null && String.isNotBlank(cd.Customer_Unit__r.Furniture_Pack__c) 
            		&& cd.Customer_Unit__r.Furniture_Package__r.Price_After_Discount__c != null && cd.Customer_Unit__r.Furniture_Package_Paid_Amount__c != null 
            		&& cd.Customer_Unit__r.Furniture_Package_Paid_Amount__c >= (cd.Customer_Unit__r.Furniture_Package__r.Price_After_Discount__c * 1.05);
    }
    
    public static Task buildTaskForCommissionDetail(Id commissionDetailId) {
        List<Group> salesAdminQueue = [select Id from Group where DeveloperName = 'Commissions_Sales_Admin_Review' AND Type = 'Queue'];
        Task tsk = new Task();
        tsk.ActivityDate = Date.today().addDays(2);
        tsk.Assigned_Department__c = 'Sales Admin';
        tsk.Due_Date__c = Date.today().addDays(2);
        tsk.Subject = 'Sales Admin - Decision';
        tsk.Task_Owner__c = 'Sales Admin';
        tsk.Task_Type__c = 'Commissions';
        tsk.WhatId = commissionDetailId;
        tsk.RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('Commissions').getRecordTypeId();
        if(salesAdminQueue != null) {
            tsk.OwnerId = salesAdminQueue[0].Id;
        }
        return tsk;
    }

    global class RequestWrapper {
        global String commissionDetailId;
        global String salesBookingNumber;
        global String status; //Approved/Rejected
        global String description;
        global List<Payables> payables;
    }

    global class Payables {
        global String supplierType;
        global Decimal commissionAmount;
        global Decimal commissionPercent;
        global Decimal finalAmount;
        global List<Adjustment> adjustment;
    }
    
    global class Adjustment {
        global String type;
        global Decimal amount;
    } 

    global class ResponseWrapper {
        global String status;
        global Integer statusCode;
        global String message;
        global String commissionId;

        global ResponseWrapper() {}

        global ResponseWrapper(String status, Integer statusCode, String message, String commissionId) {
            this.status = status;
            this.statusCode = statusCode;
            this.message = message;
            this.commissionId = commissionId; 
        }
    }
}