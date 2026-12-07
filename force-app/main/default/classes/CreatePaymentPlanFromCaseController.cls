public without sharing class CreatePaymentPlanFromCaseController {


    public class InitValues{
        @AuraEnabled
        public Id bookingId {get; set;}
        @AuraEnabled public List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments> selectedPaymentPlanAndItsRevisedInstallments{get;set;}
        @AuraEnabled public List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments> selectedPaymentPlanAndItsOriginalInstallments{get;set;}
    }

    @AuraEnabled
    public static InitValues getInitValues(Id recordId){
        
        Case caseObj = [SELECT Id, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Sales_Booking__c, New_Customer_Unit__r.Sales_Booking__c, New_Customer_Unit__c FROM Case WHERE Id =: recordId];
        Id bookingId = caseObj?.Existing_Customer_Unit__r?.Sales_Booking__c;
        Id oldCustomerUnitId = caseObj?.Existing_Customer_Unit__c;
        Id newCustomerUnitId = caseObj?.New_Customer_Unit__c;
        /*
        Selected_Payment_Plan__c selectedPP = [
            SELECT
                Id, Is_Active__c, Sales_Booking__r.Name, Payment_Plan__c,
                Payment_Plan__r.Name, Payment_Plan__r.Monthly_Installments_Plan__c
            FROM Selected_Payment_Plan__c
            WHERE Customer_Unit__c =: oldCustomerUnitId
        ];
        List<String> pliCustomFields = CaseTriggerHelper.getCustomFields('Payment_Line_Item__c');
        String pliquery = ''+
        'SELECT '+
        ' '+String.join(pliCustomFields, ', ')+' '+
        'FROM Payment_Line_Item__c '+
        'WHERE Selected_Payment_Plan__c =: \''+selectedPP.Id+'\'';
        System.debug('pliquery: '+pliquery);

        List<Payment_Line_Item__c> plis = Database.query(pliquery);
         */
        /* [
            SELECT
                Id, Selected_Payment_Plan__c, Percent__c, Balance_to_Pay__c
            FROM
                Payment_Line_Item__c
            WHERE
                Selected_Payment_Plan__c = :selectedPP.Id
        ]; */

        /* 
        List<Payment_Line_Item__c> newplis = new List<Payment_Line_Item__c>();
        Selected_Payment_Plan__c newlyAddedSpp = new Selected_Payment_Plan__c();

        
        if(noamtpli != null && noamtpli.Percent__c != null){
            noamtpli.Selected_Payment_Plan__c = newlyAddedSpp?.Id;
            noamtpli.Payment_Date__c = System.today();
            noamtpli.Installment__c = 'DP';
        }
        */


        Map<Id,Decimal> selectedPaymentPlanIds = new Map<Id,Decimal>();
        List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments> wrapperRevisedList = new List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments>();
        List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments> wrapperOriginalList = new List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments>();
        List<AggregateResult> ars = [
            SELECT Customer_Unit__c, MAX(Version__c) maxVersion
            FROM Selected_Payment_Plan__c 
            WHERE Customer_Unit__c = : oldCustomerUnitId AND Is_Active__c = TRUE
            GROUP BY Customer_Unit__c
        ];
        System.debug('check agregate--'+ars);
        for (AggregateResult ar : [
                                    SELECT Customer_Unit__c, MAX(Version__c) maxVersion
                                    FROM Selected_Payment_Plan__c 
                                    WHERE Customer_Unit__c = : oldCustomerUnitId
                                            AND Is_Active__c = TRUE
                                    GROUP BY Customer_Unit__c
        ]){
            selectedPaymentPlanIds.put((Id) ar.get('Customer_Unit__c') , (Decimal) ar.get('maxVersion'));
        }

        for(Selected_Payment_Plan__c selectedPP : [SELECT id,Customer_Unit__c,Version__c from Selected_Payment_Plan__c where Customer_Unit__c  =: oldCustomerUnitId AND Version__c =: selectedPaymentPlanIds.get(oldCustomerUnitId)  ORDER BY Version__c DESC LIMIT 1]){
            createSRForAOPTController.selectedPaymentPlanAndItsInstallments wrapper2 = new createSRForAOPTController.selectedPaymentPlanAndItsInstallments();
            wrapper2.selectedPaymentPlanId = selectedPP.Id;
            wrapper2.customerUnitId = selectedPP.Customer_Unit__c;
            wrapper2.scheduledPPLineItems = getPaymentLineItemsForSelectedPaymentPlan(selectedPP.Id);
            wrapperRevisedList.add(wrapper2);
        }

        for(Selected_Payment_Plan__c selectedPP : [SELECT id,Customer_Unit__c,Version__c from Selected_Payment_Plan__c where Customer_Unit__c  =: oldCustomerUnitId AND Is_Active__c = true  ORDER BY Version__c DESC LIMIT 1]){
            createSRForAOPTController.selectedPaymentPlanAndItsInstallments wrapper2 = new createSRForAOPTController.selectedPaymentPlanAndItsInstallments();
            wrapper2.selectedPaymentPlanId = selectedPP.Id;
            wrapper2.customerUnitId = selectedPP.Customer_Unit__c;
            wrapper2.scheduledPPLineItems = getPaymentLineItemsForSelectedPaymentPlan(selectedPP.Id);
            wrapperOriginalList.add(wrapper2);
        }

        InitValues result = new InitValues();
        result.selectedPaymentPlanAndItsOriginalInstallments = wrapperOriginalList;
        result.selectedPaymentPlanAndItsRevisedInstallments = wrapperRevisedList;
        result.bookingId = bookingId;
        return result;
    }


    public static List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> getPaymentLineItemsForSelectedPaymentPlan(Id paymentPlanId){
        List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> listOfScheduledPPWrapper = new List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper>();
        List<PaymentPlanModificationsController.dropdownOptionsWrapper> listOfDueTypesWrapper = new List<PaymentPlanModificationsController.dropdownOptionsWrapper>();
        Selected_Payment_Plan__c selectedPP = [SELECT Id,Is_Active__c,Sales_Booking__r.Name,Payment_Plan__c, Payment_Plan__r.Name,Payment_Plan__r.Monthly_Installments_Plan__c from Selected_Payment_Plan__c where id =: paymentPlanId];
        List<Payment_Line_Item__c> listOfPPLineItems = [SELECT id,Balance_to_Pay__c,Installment__c,Aggregated_Payment_Line_Item__c, Due_Amount__c, Due_Type__c, Percent__c, Milestone__c, Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Invoice_Generated__c,Selected_Payment_Plan__c from Payment_Line_Item__c where Selected_Payment_Plan__c =: paymentPlanId ORDER BY Installment__c];
       // List<Payment_Line_Item__c> listOfPPLineItems = [SELECT id,Installment__c,Aggregated_Payment_Line_Item__c, Due_Amount__c, Due_Type__c, Percent__c, Milestone__c, Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Invoice_Generated__c,Selected_Payment_Plan__c from Payment_Line_Item__c where Selected_Payment_Plan__c =: paymentPlanId];
        Integer indexVal = 0;
        Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Payment_Schedule__c');
        for(String picVal : CommonUtility.getPicklistLabelsAndValues(paymentScheduledType , 'Due_Type__c').keySet()){
            PaymentPlanModificationsController.dropdownOptionsWrapper dueTypeWrapper = new PaymentPlanModificationsController.dropdownOptionsWrapper();
            dueTypeWrapper.label = picVal;
            dueTypeWrapper.value = picVal;
            listOfDueTypesWrapper.add(dueTypeWrapper);
        }

        Map<String, List<PaymentPlanModificationsController.dropdownOptionsWrapper>> milestoneMap = PaymentPlanModificationsController.getAllActiveMilestones();
        if(listOfPPLineItems.size() > 0){
            PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper noamtpli = new PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper();
            for (Payment_Line_Item__c itr : listOfPPLineItems) {
                Payment_Line_Item__c schedulePP = itr;
                // if(itr.Balance_to_Pay__c == 0){
                //     if(noamtpli.SPPercent != null)
                //         noamtpli.SPPercent += itr.Percent__c != null ? itr.Percent__c : 0;
                //     else{
                //         noamtpli.paymentPlanLineItemId = schedulePP.Id;
                //         noamtpli.aggregatedPaymentLineItemId=schedulePP.Aggregated_Payment_Line_Item__c;
                //         noamtpli.index = indexVal += 1;
                //         noamtpli.SPDate = schedulePP.Payment_Date__c;
                //         noamtpli.SPName = schedulePP.Installment__c;
                //         noamtpli.SPPercent = schedulePP.Percent__c;
                //         noamtpli.SPPayment_Milestone = schedulePP.Milestone__c;
                //         noamtpli.milestoneDays = schedulePP.Milestone__r.Days__c;
                //         noamtpli.DueType = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? schedulePP.Due_Type__c : 'Date Based';
                //         noamtpli.isDisabled = true;
                //         noamtpli.MilestoneArabicName = schedulePP.Payment_Milestone_Arabic__c;
                //         noamtpli.listOfMileStones = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? PaymentPlanModificationsController.getCriteriaBasedMilestones(schedulePP.Due_Type__c) : PaymentPlanModificationsController.getCriteriaBasedMilestones('Date Based');
                //         noamtpli.listOfDueTypes = listOfDueTypesWrapper;
                //         noamtpli.isInvoiceGenerated = schedulePP.Invoice_Generated__c;
                //         noamtpli.isMonthlyInstallmentPlan = (selectedPP.Payment_Plan__c != null) ? selectedPP.Payment_Plan__r.Monthly_Installments_Plan__c : false; 
                //         noamtpli.SPPercent = itr.Percent__c != null ? itr.Percent__c : 0;
                        
                //     }
                //     /*
                //     if(noamtpli.Due_Amount_Number__c != null)
                //         noamtpli.Due_Amount_Number__c += itr.Due_Amount_Number__c != null ? itr.Due_Amount_Number__c : 0;
                //     else
                //         noamtpli.Due_Amount_Number__c = itr.Due_Amount_Number__c != null ? itr.Due_Amount_Number__c : 0;
                //     if(noamtpli.Milestone__c == null){
                //         noamtpli.Milestone__c = itr.Milestone__c;
                //     }
                //     if(noamtpli.Due_Type__c == null){
                //         noamtpli.Due_Type__c = itr.Due_Type__c;
                //     }
                //     */
                //     System.debug('added .');
                // }else{
                    PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper = new PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper();
                    scheduledPPWrapper.paymentPlanLineItemId = schedulePP.Id;
                    scheduledPPWrapper.aggregatedPaymentLineItemId=schedulePP.Aggregated_Payment_Line_Item__c;
                    scheduledPPWrapper.index = indexVal += 1;
                    scheduledPPWrapper.SPDate = schedulePP.Payment_Date__c;
                    scheduledPPWrapper.SPName = schedulePP.Installment__c;
                    scheduledPPWrapper.SPPercent = schedulePP.Percent__c;
                    scheduledPPWrapper.SPPayment_Milestone = schedulePP.Milestone__c;
                    scheduledPPWrapper.milestoneDays = schedulePP.Milestone__r.Days__c;
                    scheduledPPWrapper.DueType = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? schedulePP.Due_Type__c : 'Date Based';
                    scheduledPPWrapper.isDisabled = true;
                    scheduledPPWrapper.MilestoneArabicName = schedulePP.Payment_Milestone_Arabic__c;
                    // scheduledPPWrapper.listOfMileStones = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? PaymentPlanModificationsController.getCriteriaBasedMilestones(schedulePP.Due_Type__c) : PaymentPlanModificationsController.getCriteriaBasedMilestones('Date Based');
                    scheduledPPWrapper.listOfMileStones = milestoneMap.containsKey(itr.Due_Type__c) ? milestoneMap.get(schedulePP.Due_Type__c) : milestoneMap.get('Date Based');
                    scheduledPPWrapper.listOfDueTypes = listOfDueTypesWrapper;
                    scheduledPPWrapper.isInvoiceGenerated = schedulePP.Invoice_Generated__c;
                    scheduledPPWrapper.isMonthlyInstallmentPlan = (selectedPP.Payment_Plan__c != null) ? selectedPP.Payment_Plan__r.Monthly_Installments_Plan__c : false; 
                    listOfScheduledPPWrapper.add(scheduledPPWrapper);
                    System.debug('added ..');
                // }
            }

            if (noamtpli.SPPercent != null) {
                System.debug('added ...');
                listOfScheduledPPWrapper.add(noamtpli);
            }
        }
        return (listOfScheduledPPWrapper.size() > 0) ? listOfScheduledPPWrapper : null;
    }


    @AuraEnabled
    public static string submitHandler(List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> revisedAggregatedPPs, Id recordId){
        try {

            Case caseObj = [SELECT Id, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Sales_Booking__c, New_Customer_Unit__r.Sales_Booking__c, New_Customer_Unit__c FROM Case WHERE Id =: recordId];
            Id bookingId = caseObj?.Existing_Customer_Unit__r?.Sales_Booking__c;
            Id oldCustomerUnitId = caseObj?.Existing_Customer_Unit__c;
            Id newCustomerUnitId = caseObj?.Existing_Customer_Unit__c;

            Map<Id,Customer_Unit__c> unitIdToUnitMap = new Map<Id,Customer_Unit__c>();
            if(newCustomerUnitId != null){
                for(Customer_Unit__c unit : [SELECT id,Selling_Price_Number__c from Customer_Unit__c where Id = : newCustomerUnitId]){
                    unitIdToUnitMap.put(unit.Id , unit);
                }
            }

            List<Payment_Line_Item__c> paymentLIToBeInsert = new List<Payment_Line_Item__c>();
            List<Payment_Line_Item__c> paymentLIToBeUpdated = new List<Payment_Line_Item__c>();

            Id pliId;
            for(PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper : revisedAggregatedPPs){
                if(scheduledPPWrapper.paymentPlanLineItemId != null){
                    pliId = scheduledPPWrapper.paymentPlanLineItemId;
                    break;
                }
            }
            Id selPaymentPlanId = [SELECT Id, Selected_Payment_Plan__c FROM Payment_Line_Item__c WHERE Id =: pliId LIMIT 1].Selected_Payment_Plan__c;
            Selected_Payment_Plan__c spp = [SELECT Sales_Booking__c, Case__c, Payment_Plan__c, Customer_Unit__c, Version__c FROM Selected_Payment_Plan__c WHERE Id =: selPaymentPlanId LIMIT 1];

            for(PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper : revisedAggregatedPPs){
                Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c();
                paymentLineItem.Selected_Payment_Plan__c = spp.Id;
                paymentLineItem.Payment_Date__c = scheduledPPWrapper.SPDate;
                paymentLineItem.Installment__c = scheduledPPWrapper.SPName;
                paymentLineItem.Percent__c = scheduledPPWrapper.SPPercent;
                paymentLineItem.Due_Amount_Number__c = (unitIdToUnitMap.containsKey(spp.Customer_Unit__c) && unitIdToUnitMap.get(spp.Customer_Unit__c).Selling_Price_Number__c != null && unitIdToUnitMap.get(spp.Customer_Unit__c).Selling_Price_Number__c != 0 ) ? (unitIdToUnitMap.get(spp.Customer_Unit__c).Selling_Price_Number__c * paymentLineItem.Percent__c)/100 : 0;
                paymentLineItem.Milestone__c  = scheduledPPWrapper.SPPayment_Milestone;
                paymentLineItem.Due_Type__c = (scheduledPPWrapper.DueType != '' && scheduledPPWrapper.DueType != null) ? scheduledPPWrapper.DueType : 'Date Based';
                paymentLineItem.Invoice_Generated__c = (scheduledPPWrapper.isInvoiceGenerated != null) ? Boolean.valueOf(scheduledPPWrapper.isInvoiceGenerated) : false;
                if(scheduledPPWrapper.paymentPlanLineItemId != null){
                    paymentLineItem.Id = scheduledPPWrapper.paymentPlanLineItemId;
                    paymentLIToBeUpdated.add(paymentLineItem);
                }else{
                    paymentLIToBeInsert.add(paymentLineItem);
                }
            }

            AggregateResult[] maxVersionResult = [SELECT MAX(Version__c) maxVersion 
                      FROM Aggregated_Payment_Line_Item__c 
                      WHERE Sales_Booking__c = :bookingId AND Is_Active__c = true];
            
            Decimal maxVersion = (Decimal) maxVersionResult[0].get('maxVersion');
            maxVersion = maxVersion == null ? -1 : maxVersion;

            if(paymentLIToBeInsert.size() > 0){
                List<Aggregated_Payment_Line_Item__c> aggregatedPaymentLineItems = new List<Aggregated_Payment_Line_Item__c>();
                for (Payment_Line_Item__c itr : paymentLIToBeInsert) {
                    Aggregated_Payment_Line_Item__c schedulePP = new Aggregated_Payment_Line_Item__c();
                    schedulePP.Sales_Booking__c = bookingId;
                    schedulePP.Payment_Date__c = itr.Payment_Date__c;
                    schedulePP.Version__c = maxVersion + 1;
                    schedulePP.Installment__c = itr.Installment__c;
                    schedulePP.Percent__c = itr.Percent__c;
                    schedulePP.Payment_Milestone__c = itr.Milestone__c;
                    schedulePP.Due_Type__c = itr.Due_Type__c;
                    schedulePP.Invoice_Generated__c =  itr.Invoice_Generated__c;
                    aggregatedPaymentLineItems.add(schedulePP);
                }
                insert aggregatedPaymentLineItems;
                Integer counter = 0;
                for (Aggregated_Payment_Line_Item__c itr : aggregatedPaymentLineItems) {
                    paymentLIToBeInsert[counter].Aggregated_Payment_Line_Item__c = itr.Id;
                }

                insert paymentLIToBeInsert;
            }
            if(paymentLIToBeUpdated.size() > 0){
                Update paymentLIToBeUpdated;
            }
            /* 

            AggregateResult[] unitPaymentPlanAggregateResult = [
                SELECT Customer_Unit__c, MAX(Version__c) maxUnitPaymentPlanVersion
                FROM Selected_Payment_Plan__c
                WHERE Customer_Unit__c = : newCustomerUnitId
                GROUP BY Customer_Unit__c
            ];

            Map<Id, Decimal> maxVersionByUnit = new Map<Id, Decimal>();
            for (AggregateResult ar : unitPaymentPlanAggregateResult) {
                Id customerUnitId = (Id) ar.get('Customer_Unit__c');
                Decimal maxVersion2 = (Decimal) ar.get('maxUnitPaymentPlanVersion');
                maxVersionByUnit.put(customerUnitId, maxVersion2);
            }

            Id paymentPlanId = [SELECT id,Payment_Plan__c,Customer_Unit__c from Selected_Payment_Plan__c where Customer_Unit__c =: newCustomerUnitId LIMIT 1].Payment_Plan__c;
            List<Selected_Payment_Plan__c> unitPlanToBeInsert = new List<Selected_Payment_Plan__c>();
            Selected_Payment_Plan__c sppobj = new Selected_Payment_Plan__c();
            sppobj.Sales_Booking__c = bookingId;
            sppobj.Case__c = recordId;
            sppobj.Payment_Plan__c = paymentPlanId;
            sppobj.Customer_Unit__c = newCustomerUnitId;
            sppobj.Version__c = maxVersionByUnit.get(newCustomerUnitId) + 1;
            unitPlanToBeInsert.add(sppobj);

            if(unitPlanToBeInsert.size() > 0){
                Insert unitPlanToBeInsert;
            }

            List<Payment_Line_Item__c> paymentLIToBeInsert = new List<Payment_Line_Item__c>();
            
            for(Selected_Payment_Plan__c spp : unitPlanToBeInsert){
                for(PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper : revisedAggregatedPPs){
                    Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c();
                    paymentLineItem.Selected_Payment_Plan__c = spp.Id;
                    paymentLineItem.Payment_Date__c = scheduledPPWrapper.SPDate;
                    paymentLineItem.Installment__c = scheduledPPWrapper.SPName;
                    paymentLineItem.Percent__c = scheduledPPWrapper.SPPercent;
                    paymentLineItem.Due_Amount_Number__c = (unitIdToUnitMap.containsKey(spp.Customer_Unit__c) && unitIdToUnitMap.get(spp.Customer_Unit__c).Selling_Price_Number__c != null && unitIdToUnitMap.get(spp.Customer_Unit__c).Selling_Price_Number__c != 0 ) ? (unitIdToUnitMap.get(spp.Customer_Unit__c).Selling_Price_Number__c * paymentLineItem.Percent__c)/100 : 0;
                    paymentLineItem.Milestone__c  = scheduledPPWrapper.SPPayment_Milestone;
                    paymentLineItem.Due_Type__c = (scheduledPPWrapper.DueType != '' && scheduledPPWrapper.DueType != null) ? scheduledPPWrapper.DueType : 'Date Based';
                    paymentLineItem.Invoice_Generated__c = (scheduledPPWrapper.isInvoiceGenerated != null) ? Boolean.valueOf(scheduledPPWrapper.isInvoiceGenerated) : false;
                    paymentLIToBeInsert.add(paymentLineItem);
                }
            }
            if(paymentLIToBeInsert.size() > 0){
                Insert paymentLIToBeInsert;
            } */

            update new Case(Id = recordId, Payment_Plan_Created__c = true);
            return 'success';
        } catch (Exception e) {
            return e.getMessage();
        }
    }
}