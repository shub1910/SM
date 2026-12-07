public without sharing class PaymentPlanModificationsController {
    public PaymentPlanModificationsController() {

    }
    @AuraEnabled(cacheable = true)
    public static scheduledPPLineItemsAndBookedUnitParentWrapper getPaymentPlanLineItemsOnLoad(String salesBookingID){
        return getPaymentPlanLineItemsHandler(salesBookingID);
    }
    @AuraEnabled
    public static scheduledPPLineItemsAndBookedUnitParentWrapper getPaymentPlanLineItemsOnRefresh(String salesBookingID){
        return getPaymentPlanLineItemsHandler(salesBookingID);
    }

    // Add new method for submitting for approval
    @AuraEnabled
    public static String submitForApproval(String salesBookingId, String remarks) {
        try {
            // Get the sales booking record
            Sales_Booking__c booking = [SELECT Id, Name, Deal_Modification_Approval_Status__c 
                                      FROM Sales_Booking__c 
                                      WHERE Id = :salesBookingId];

           // Create the approval process request
            Approval.ProcessSubmitRequest approvalRequest = new Approval.ProcessSubmitRequest();
            approvalRequest.setComments(remarks);
            approvalRequest.setObjectId(salesBookingId);
            // Specify the approval process name
            approvalRequest.setProcessDefinitionNameOrId('SB_Change_Approval_Process');
            approvalRequest.setSkipEntryCriteria(true);
            
            // Submit the record for approval
            Approval.ProcessResult result = Approval.process(approvalRequest);
            if (result.isSuccess()) {
                // Update the booking status
                booking.Deal_Modification_Approval_Status__c = 'Pending Approval';
                update booking;
                
                return 'success';
            } else {
                throw new AuraHandledException('Failed to submit for approval: ' + result.getErrors()[0].getMessage());
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    public static scheduledPPLineItemsAndBookedUnitParentWrapper getPaymentPlanLineItemsHandler(String salesBookingID){
        try {
            
            List<dropdownOptionsWrapper> listOfDueTypesWrapper = new List<dropdownOptionsWrapper>();
            List<scheduledPPForSelectedPaymentPlanWrapper> listOfScheduledPPWrapper = new List<scheduledPPForSelectedPaymentPlanWrapper>();
            List<InventoryBookingController.selectedInventoriesWrapper> bookedUnitWrapperList = new List<InventoryBookingController.selectedInventoriesWrapper>();
            Map<Id, List<Other_Charges__c>> projectToOtherChargesMap =new Map<Id, List<Other_Charges__c>>();
            Map<String,Decimal> projectToRegFeesVatRateMap = new Map <String,Decimal>();
            Integer indexVal = 0;
            Sales_Booking__c sb = [SELECT id,Project__r.Country__c, Project__r.Project_City__c,Is_Request_For_Correction__c from Sales_Booking__c where id =: salesBookingID];
            String projectId = [SELECT Id,project__c from Sales_Booking__c where id =: salesBookingID].project__c;
            List<Customer_Unit__c> unitList = [SELECT Id,Discount_Amount_Number__c,Name,Project__c,Project__r.Name,Project__r.Country__c,Project__r.Project_City__c, Unit_Price_Number__c,No_of_Bedrooms__c,Unit_Type__c,Token_Amount_Number__c,Building__c,Inventory__c,Inventory__r.Applicable_Discoount__c,Inventory__r.Unit_Name__c,Sales_Booking__c,Other_Charges_Number__c,Registration_Fees_Number__c,VAT_Rate__c,VAT_Amount__c,Registration_Fees_with_VAT__c,(SELECT Id,Name,Charges_Name__c,Amount__c,Type__c,Rate__c,VAT_Rate__c,Sales_Booking__c,Customer_Unit__c,Other_Charge__c from Customer_Unit_Other_Charges__r) from Customer_Unit__c where Sales_Booking__c =: salesBookingID];
            Boolean isMonthlyInstallment = [SELECT id,Is_Active__c,Payment_Plan__r.Monthly_Installments_Plan__c from Selected_Payment_Plan__c where Customer_Unit__c =: unitList[0].Id AND Is_Active__c = true LIMIT 1].Payment_Plan__r.Monthly_Installments_Plan__c;
            
            /* List<Aggregated_Payment_Line_Item__c> listOfPPLineItems = [SELECT id,Installment__c, Due_Amount__c, Due_Type__c, Percent__c, Sales_Booking__c, Payment_Milestone__c, Payment_Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Invoice_Generated__c 
             from Aggregated_Payment_Line_Item__c where Sales_Booking__c =: salesBookingID]; */
            List<Payment_Line_Item__c> plis = [
                SELECT Id, Aggregated_Payment_Line_Item__c,
                    Aggregated_Payment_Line_Item__r.Installment__c, Aggregated_Payment_Line_Item__r.Due_Amount__c, Aggregated_Payment_Line_Item__r.Due_Type__c,
                    Aggregated_Payment_Line_Item__r.Percent__c, Aggregated_Payment_Line_Item__r.Sales_Booking__c,
                    Aggregated_Payment_Line_Item__r.Payment_Milestone__c, Aggregated_Payment_Line_Item__r.Payment_Milestone__r.Days__c, Aggregated_Payment_Line_Item__r.Payment_Date__c,
                    Aggregated_Payment_Line_Item__r.Payment_Milestone_Arabic__c, Aggregated_Payment_Line_Item__r.Invoice_Generated__c 
                FROM Payment_Line_Item__c 
                WHERE Aggregated_Payment_Line_Item__r.Sales_Booking__c =: salesBookingID AND Selected_Payment_Plan__r.Status__c = 'Active' AND Selected_Payment_Plan__r.Version__c != 0
            ];
            Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Payment_Schedule__c');
            for(String picVal : CommonUtility.getPicklistLabelsAndValues(paymentScheduledType , 'Due_Type__c').keySet()){
                dropdownOptionsWrapper dueTypeWrapper = new dropdownOptionsWrapper();
                dueTypeWrapper.label = picVal;
                dueTypeWrapper.value = picVal;
                listOfDueTypesWrapper.add(dueTypeWrapper);
            }
            // if(listOfPPLineItems.size() > 0){
            if(plis.size() > 0){
                for(Payment_Line_Item__c schedulePP : plis){
                    scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper = new scheduledPPForSelectedPaymentPlanWrapper();
                    scheduledPPWrapper.aggregatedPaymentLineItemId=schedulePP.Aggregated_Payment_Line_Item__c;
                    scheduledPPWrapper.index = indexVal += 1;
                    scheduledPPWrapper.SPDate = schedulePP.Aggregated_Payment_Line_Item__r.Payment_Date__c;
                    scheduledPPWrapper.SPName = schedulePP.Aggregated_Payment_Line_Item__r.Installment__c;
                    scheduledPPWrapper.SPPercent = schedulePP.Aggregated_Payment_Line_Item__r.Percent__c;
                    scheduledPPWrapper.SPPayment_Milestone = schedulePP.Aggregated_Payment_Line_Item__r.Payment_Milestone__c;
                    scheduledPPWrapper.milestoneDays = schedulePP.Aggregated_Payment_Line_Item__r.Payment_Milestone__r.Days__c;
                    scheduledPPWrapper.DueType = (schedulePP.Aggregated_Payment_Line_Item__r.Due_Type__c != '' && schedulePP.Aggregated_Payment_Line_Item__r.Due_Type__c != null) ? schedulePP.Aggregated_Payment_Line_Item__r.Due_Type__c : 'Date Based';
                    scheduledPPWrapper.isDisabled = true;
                    scheduledPPWrapper.MilestoneArabicName = schedulePP.Aggregated_Payment_Line_Item__r.Payment_Milestone_Arabic__c;
                    scheduledPPWrapper.listOfMileStones = (schedulePP.Aggregated_Payment_Line_Item__r.Due_Type__c != '' && schedulePP.Aggregated_Payment_Line_Item__r.Due_Type__c != null) ? PaymentPlanModificationsController.getCriteriaBasedMilestones(schedulePP.Aggregated_Payment_Line_Item__r.Due_Type__c) : PaymentPlanModificationsController.getCriteriaBasedMilestones('Date Based');
                    scheduledPPWrapper.isInvoiceGenerated = schedulePP.Aggregated_Payment_Line_Item__r.Invoice_Generated__c;
                    scheduledPPWrapper.listOfDueTypes = listOfDueTypesWrapper;
                    scheduledPPWrapper.isDLDApplied = (sb.Project__r.Country__c == 'United Arab Emirates' && sb.Project__r.Project_City__c == 'Dubai') ? true : false;
                    scheduledPPWrapper.isMonthlyInstallmentPlan = isMonthlyInstallment;
                    listOfScheduledPPWrapper.add(scheduledPPWrapper);
                }
            }
            for( Project__c project: [SELECT Id, (SELECT Id, Price_Number__c, Rate__c, Calculation_Type__c from Other_Charges__r ) FROM Project__c]){
                projectToOtherChargesMap.put(project.Id, project.Other_Charges__r);
            }
            for(Transaction_Type__c transactionType : [SELECT Id,Project__c,Usage_Type__c,VAT_Rate__c,Memo_Line_Name__c,Billing_Line__c from Transaction_Type__c where Project__c =: projectId]){
                if(transactionType.Memo_Line_Name__c == 'Registration Fees'){
                    Decimal vatRate = (transactionType.VAT_Rate__c != null) ? transactionType.VAT_Rate__c : 0;
                    projectToRegFeesVatRateMap.put(transactionType.Project__c , vatRate);
                }
            }
            List<InventoryBookingController.milestoneWrapper> discountTypeWrapper = new List<InventoryBookingController.milestoneWrapper>();
            List<String> disType = new List<String>{'Percentage','Amount'};
            for(String type : disType){
                InventoryBookingController.milestoneWrapper wrap = new InventoryBookingController.milestoneWrapper();
                wrap.label = type;
                wrap.value = type;
                discountTypeWrapper.add(wrap);
            }
            Boolean isApplicableForDiscount = false;
            String userRoleName = [SELECT id,Profile.Name  from user where id =: UserInfo.getUserId()].Profile.Name;
            for(String role : new List<String>{'Head of Sales' , 'Sales Executive' , 'Sales Manager', 'Sales Admin' , 'System Administrator'}){
                //need to remove 'System Administrator' profile before moving (using this for testing purpose)
                if(userRoleName != null && userRoleName.contains(role)){
                    isApplicableForDiscount = true;
                    break;
                }
            }
            if(unitList.size() > 0){
                for(Customer_Unit__c selectedInventory : unitList){
                    InventoryBookingController.selectedInventoriesWrapper inventoryWrapper = new InventoryBookingController.selectedInventoriesWrapper();
                    
                    /*List<Other_Charges__c> otherChargesList= projectToOtherChargesMap.get(selectedInventory.Project__c);
                    Decimal totalPrice=0;
                    if(otherChargesList != null && otherChargesList.size() > 0){
                        for(Other_Charges__c oc: otherChargesList){
                            if( oc.Calculation_Type__c == '% of Basic' && selectedInventory.Unit_Price_Number__c!= NULL){
                            totalprice +=(oc.Rate__c / 100) * selectedInventory.Unit_Price_Number__c ;
                        }     
                        else{
                            totalPrice += oc.Price_Number__c;
                        }
                            
                        }
                    }listOfOtherCharges //commeted */
                    List<InventoryBookingController.OtherChargesWrapper> ocWrapperList = new List<InventoryBookingController.OtherChargesWrapper>();
                    if(selectedInventory.Customer_Unit_Other_Charges__r != null && selectedInventory.Customer_Unit_Other_Charges__r.size() > 0){
                        for(Customer_Unit_Other_Charges__c unitOC : selectedInventory.Customer_Unit_Other_Charges__r){
                            InventoryBookingController.OtherChargesWrapper OCWrapper = new InventoryBookingController.OtherChargesWrapper();
                            OCWrapper.chargesName =  unitOC.Charges_Name__c;  OCWrapper.chargesId = unitOC.Id;  OCWrapper.chargesAmount = unitOC.Amount__c;
                            OCWrapper.chargesType = unitOC.Type__c;    OCWrapper.chargesPercentageRate = unitOC.Rate__c;  OCWrapper.chargesVatRate = unitOC.VAT_Rate__c;   ocWrapperList.add(OCWrapper);
                        }
                    }
                    selectedInventory.Unit_Price_Number__c = (selectedInventory.Unit_Price_Number__c != null) ? selectedInventory.Unit_Price_Number__c : 0;
                    inventoryWrapper.selectedUnit = selectedInventory;
                    inventoryWrapper.listOfOtherCharges = (ocWrapperList != null && ocWrapperList.size() > 0) ? ocWrapperList : null;
                    inventoryWrapper.newTokenAmount = (selectedInventory.Token_Amount_Number__c != null) ? selectedInventory.Token_Amount_Number__c : 0;
                    inventoryWrapper.regisFees = (selectedInventory.Registration_Fees_Number__c != null) ? selectedInventory.Registration_Fees_Number__c : 0;
                    inventoryWrapper.otherCharges = (selectedInventory.Other_Charges_Number__c != null) ? selectedInventory.Other_Charges_Number__c : 0;
                    inventoryWrapper.discountAmount = (selectedInventory.Discount_Amount_Number__c != null) ? selectedInventory.Discount_Amount_Number__c :0;//(selectedInventory.Applicable_Discoount__c != null) ? (selectedInventory.Unit_Price_Number__c * selectedInventory.Applicable_Discoount__c)/100 : 0;
                    inventoryWrapper.sellingPrice = selectedInventory.Unit_Price_Number__c - inventoryWrapper.discountAmount;
                    System.debug('thedebug: prod: sellingPrice: '+inventoryWrapper.sellingPrice+', otherCharges: '+inventoryWrapper.otherCharges+', Registration_Fees_with_VAT__c: '+selectedInventory.Registration_Fees_with_VAT__c+', VAT_Amount__c: '+selectedInventory.VAT_Amount__c);
                    inventoryWrapper.netAmount = inventoryWrapper.sellingPrice + inventoryWrapper.otherCharges + (selectedInventory.Registration_Fees_with_VAT__c ?? 0) + (selectedInventory.VAT_Amount__c ?? 0);
                    System.debug('thedebug: prod: netAmount: '+inventoryWrapper.netAmount);
                    inventoryWrapper.isApplicableForDiscount = !isApplicableForDiscount;
                    inventoryWrapper.isApplyBtnDisabled = true;//(isApplicableForDiscount == true && selectedInventory.Inventory__r.Applicable_Discoount__c != null) ? false : true;
                    inventoryWrapper.isShowInventoryLevelPaymentPlan = false;
                    inventoryWrapper.isAppliedDLD = (selectedInventory.Project__r.Country__c == 'United Arab Emirates' && selectedInventory.Project__r.Project_City__c == 'Dubai') ? true : false;
                    inventoryWrapper.isDiscountApplied = false;
                    inventoryWrapper.vatRate = (selectedInventory.VAT_Rate__c != null) ? selectedInventory.VAT_Rate__c : 0;
                    inventoryWrapper.vatAmount = (selectedInventory.VAT_Amount__c != null) ? selectedInventory.VAT_Amount__c : 0;
                    inventoryWrapper.regFeesWithVatRate = (selectedInventory.Registration_Fees_with_VAT__c != null) ? selectedInventory.Registration_Fees_with_VAT__c : 0;
                    inventoryWrapper.regFeesVatRate = (projectToRegFeesVatRateMap.containsKey(selectedInventory.Project__c)) && (projectToRegFeesVatRateMap.get(selectedInventory.Project__c) != null) ? (projectToRegFeesVatRateMap.get(selectedInventory.Project__c)) : 0;
                    inventoryWrapper.discountType = discountTypeWrapper;
                    inventoryWrapper.discountTypeDefaultValue = 'Percentage';
                    inventoryWrapper.discountPercentAndAmountValue = 0;
                    bookedUnitWrapperList.add(inventoryWrapper);
                }
            }
            scheduledPPLineItemsAndBookedUnitParentWrapper parentWrapper = new scheduledPPLineItemsAndBookedUnitParentWrapper();
            parentWrapper.scheduledPPForSelectedPaymentPlanWrapper = listOfScheduledPPWrapper;
            parentWrapper.bookedUnitWrapper = bookedUnitWrapperList;
            parentWrapper.isRequestForCorrection = sb.Is_Request_For_Correction__c;
            return parentWrapper;
        } catch (Exception e) {
            system.debug('error at line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static List<dropdownOptionsWrapper> getListOfBuildingPlansForSelectedBooking(String salesBookingId){
        try {
            List<dropdownOptionsWrapper> listOfDefaultwrapper = new List<dropdownOptionsWrapper>();
            List<dropdownOptionsWrapper> listOfNonDefaultwrapper = new List<dropdownOptionsWrapper>();
            List<dropdownOptionsWrapper> listOfAllActivePPtwrapper = new List<dropdownOptionsWrapper>();
            Id buildingId = [SELECT Id,Building__c,Sales_Booking__c from Customer_Unit__c where Sales_Booking__c =: salesBookingId][0].Building__c;
            for(Payment_Plan__c paymentPlan : [SELECT Id,Building__c,Active__c, Default_Plan__c, name from Payment_Plan__c where Building__c =: buildingId AND Active__c = true ORDER BY Default_Plan__c]){
                
                if(!paymentPlan.Default_Plan__c){
                    dropdownOptionsWrapper wrapper = new dropdownOptionsWrapper();
                    wrapper.label = paymentPlan.Name;
                    wrapper.value = paymentPlan.Id;
                    listOfNonDefaultwrapper.add(wrapper);
                }else{
                    dropdownOptionsWrapper wrapper = new dropdownOptionsWrapper();
                    wrapper.label = paymentPlan.Name;
                    wrapper.value = paymentPlan.Id;
                    listOfDefaultwrapper.add(wrapper);
                }
            }
            if(listOfDefaultwrapper.size() > 0){
                listOfAllActivePPtwrapper.addAll(listOfDefaultwrapper);
            }
            if(listOfNonDefaultwrapper.size() > 0){
                listOfAllActivePPtwrapper.addAll(listOfNonDefaultwrapper);
            }
            
            return listOfAllActivePPtwrapper.size() > 0 ? listOfAllActivePPtwrapper : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static List<dropdownOptionsWrapper> getCriteriaBasedMilestones(String selectedCriteria){
        try {
            //fetching list of mileStones to feed in dropdown
            List<dropdownOptionsWrapper> listOfMSWrapper = new List<dropdownOptionsWrapper>();
            for(Payment_Milestones__c pms : [select id,name,Milestone_Event__c from Payment_Milestones__c where Type__c =: selectedCriteria AND Active__c = true]){
                dropdownOptionsWrapper msWrapper = new dropdownOptionsWrapper();
                msWrapper.label = pms.Milestone_Event__c;
                msWrapper.value = pms.Id;
                listOfMSWrapper.add(msWrapper);
            }
            return listOfMSWrapper;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static Map<String, List<dropdownOptionsWrapper>> getAllActiveMilestones() {
    try {
        Map<String, List<dropdownOptionsWrapper>> milestonesMap = new Map<String, List<dropdownOptionsWrapper>>();

        for (Payment_Milestones__c pms : [
            SELECT Id, Name, Milestone_Event__c, Type__c 
            FROM Payment_Milestones__c 
            WHERE Active__c = true
        ]) {
           
            dropdownOptionsWrapper msWrapper = new dropdownOptionsWrapper();
            msWrapper.label = pms.Milestone_Event__c;
            msWrapper.value = pms.Id;

         
            if (!milestonesMap.containsKey(pms.Type__c)) {
                milestonesMap.put(pms.Type__c, new List<dropdownOptionsWrapper>());
            }
            milestonesMap.get(pms.Type__c).add(msWrapper);
        }

        return milestonesMap;
    } catch (Exception e) {
        throw new AuraHandledException(e.getMessage());
    }
}


    @AuraEnabled
    public static string getSelectedMilestonesArabicName(String selectedMilestoneId){
        try {
            return [SELECT Id,Milestone_Event_Arabic__c from Payment_Milestones__c where id =: selectedMilestoneId].Milestone_Event_Arabic__c;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static string reSubmitForApprovalHandler(String correctionValue , String salesbookingId){
        try {
            Sales_Booking__c booking = new Sales_Booking__c(Id = salesBookingId);
            booking.Submitter_Comment__c = correctionValue;
            booking.Is_Request_For_Correction__c = false;
            update booking;
            Sales_Booking__c sb = [SELECT Name,OwnerId,Approval_Level__c,Head_of_Sales__c,Id,Approval_Status__c,Updated_HOS__c,Assigned_Approver_2__c,Project__r.Name,Sales_Type__c,Project__r.Country__c,Project__r.Project_Currency__c,Lead__r.Name,Lead__r.Email,Lead__r.MobilePhone,Is_Request_For_Correction__c,Total_Booking_Amount_Number__c,Discount_Amount__c,Registration_Fees__c,Other_Charges__c,Total_Token_Amount_Paid_Number__c,Selling_Price__c,Net_Amount__c,Approver_Comment__c,Submitter_Comment__c,Owner.Name FROM Sales_Booking__c where id =: salesbookingId];
            EmailTemplate emailTemplateLevel1 = [SELECT Id, Name,Subject  FROM EmailTemplate WHERE Name = 'Email Notification To SB approver on Task Complete L1'];
            EmailTemplate emailTemplateLevel2 = [SELECT Id, Name,Subject  FROM EmailTemplate WHERE Name = 'Email Notification To SB approver on Task Complete L2'];
            Task taskToUpdate = [SELECT id,WhatId,status,Subject from task where whatId =: salesbookingId AND Subject LIKE : 'Request for correction%' AND status = 'Open'];
            if(taskToUpdate != null){
                taskToUpdate.Status = 'Completed';
                update taskToUpdate;
            }
            if(sb.Approval_Status__c == 'Under Approval'){
               // SalesBookingManageApprovalController.sendEmailNotificationToTaskOwner(salesBookingId , sb.Updated_HOS__c , emailTemplateLevel1.Id);
            }else if(sb.Approval_Level__c == 'Level 2' && sb.Approval_Status__c == 'HOS approved'){
                //SalesBookingManageApprovalController.sendEmailNotificationToTaskOwner(salesBookingId , sb.Assigned_Approver_2__c , emailTemplateLevel2.Id);
            }
            return 'success';
        } catch (Exception e) {
            //throw new AuraHandledException(e.getMessage());
            return 'error';
        }
    }
    @AuraEnabled
    public static String updatePaymentLineItem(List<scheduledPPForSelectedPaymentPlanWrapper> updatedPaymentPlanLineItems , String salesbookingId , List<InventoryBookingController.selectedInventoriesWrapper> updatedUnitList , Boolean isChangePaymentPlan , Boolean isAmendPlan , String selectedPPId) {
        try {
            if(isAmendPlan){
                Map<Id, Aggregated_Payment_Line_Item__c> mapOfAggregatedPLI = new Map<Id, Aggregated_Payment_Line_Item__c>([SELECT id, Installment__c, Due_Amount__c, Due_Type__c, Percent__c, Sales_Booking__c, Payment_Milestone__c, Payment_Milestone__r.Days__c, Payment_Date__c, Payment_Milestone_Arabic__c FROM Aggregated_Payment_Line_Item__c WHERE Sales_Booking__c = :salesbookingId]);
                List<Aggregated_Payment_Line_Item__c> itemsToRemove = new List<Aggregated_Payment_Line_Item__c>();
                List<Aggregated_Payment_Line_Item__c> agreementPPLineItemsUpsertList = new List<Aggregated_Payment_Line_Item__c>();
                List<Customer_Unit__c> unitList = new List<Customer_Unit__c>();
                Sales_Booking__c createdSalesBooking = [SELECT Id,createdDate from Sales_Booking__c where id =: salesbookingId];
                Set<Id> updatedIds = new Set<Id>();
                //preparing MAP for UI payment scheduled line items milestoneIdToMilestoneDays
               /*  Map<Id,Decimal> milestoneIdToMilestoneDays = new Map<Id,Decimal>();
                Map<Id,String> milestoneIdToMilestoneName = new map<Id,String>();
                for(Payment_Milestones__c payMS : [select id,Days__c,name,Milestone_Event__c from Payment_Milestones__c]){
                    milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
                    milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
                } */

                //preparing MAP for UI payment scheduled line items milestoneIdToMilestoneDays
                /*  Added this in existing method which will fetch the dates based on the milestone selected
                    modified data : 21-6-24
                    modified by : Rahul salunke
                */
                Map<Id,Decimal> milestoneIdToMilestoneDays = new Map<Id,Decimal>();
                Map<Id,Decimal> milestoneIdToMilestoneMonths = new Map<Id,Decimal>();
                Map<Id,String> milestoneIdToMilestoneName = new map<Id,String>();
                Map<String,String> milestoneIdToEventType = new Map<String,String>();
                for(Payment_Milestones__c payMS : [select id,Days__c,name,Milestone_Event__c,Event_Type__c,Months__c from Payment_Milestones__c]){
                    milestoneIdToEventType.put(payMS.Id , payMS.Event_Type__c);
                    milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
                    milestoneIdToMilestoneMonths.put(payMS.Id, payMS.Months__c);
                    milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
                    
                }

                // preparing map for payment milestone id to name for milestone name immadiate
                Map<Id,String> milestoneIdToName = new Map<Id,String>();
                for(Payment_Milestones__c payMS : [SELECT id,Milestone_Event__c,Type__c from Payment_Milestones__c]){
                    if(!milestoneIdToName.containsKey(payMS.Id)){
                        milestoneIdToName.put(payMS.Id, payMS.Milestone_Event__c);
                    }
                }
                //preparing list of Aggregated_Payment_Line_Item__c to upsert
                Date todaysDateForAggregated;
                if(updatedPaymentPlanLineItems.size() > 0){
                    for (scheduledPPForSelectedPaymentPlanWrapper scheduledItem : updatedPaymentPlanLineItems) {
                        updatedIds.add(scheduledItem.aggregatedPaymentLineItemId);
                        DateTime payDate;// = (numberOfMilestonePaymentDays != null) ? createdSalesBooking.createdDate + numberOfMilestonePaymentDays : null;
                        if(milestoneIdToEventType.containsKey(scheduledItem.SPPayment_Milestone)){
                            if((milestoneIdToName.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToName.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('BOOKING DATE'))){
                                if(milestoneIdToEventType.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Months')){
                                    Integer numberOfMonths = (milestoneIdToMilestoneMonths.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToMilestoneMonths.get(scheduledItem.SPPayment_Milestone) != null) ? (Integer) milestoneIdToMilestoneMonths.get(scheduledItem.SPPayment_Milestone) : 0;
                                    payDate = createdSalesBooking.createdDate.addMonths(NumberOfMonths);
                                }else if(milestoneIdToEventType.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Days')){
                                    Integer numberOfDays = (milestoneIdToMilestoneDays.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToMilestoneDays.get(scheduledItem.SPPayment_Milestone) != null) ? (Integer) milestoneIdToMilestoneDays.get(scheduledItem.SPPayment_Milestone) : 0;
                                    payDate = createdSalesBooking.createdDate.addDays(numberOfDays);
                                }
                            }
                        }
                        if (mapOfAggregatedPLI.containsKey(scheduledItem.aggregatedPaymentLineItemId)) {
                            Aggregated_Payment_Line_Item__c agreementPPLineItem = mapOfAggregatedPLI.get(scheduledItem.aggregatedPaymentLineItemId);
                            agreementPPLineItem.Installment__c = scheduledItem.SPName;
                            agreementPPLineItem.Percent__c = scheduledItem.SPPercent;
                            agreementPPLineItem.Due_Type__c = scheduledItem.DueType;
                            if((milestoneIdToName.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToName.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Immediate'))){
                                agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate :  System.today();
                                todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                                system.debug('inside immediate => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                            }else if((milestoneIdToName.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToName.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Due On'))){
                                agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate : (todaysDateForAggregated != null) ? todaysDateForAggregated.addMonths(1) : null;
                                todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                                system.debug('inside due on => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                            }else{ agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate :  (payDate != null) ?  payDate.Date() : null ;
                            }
                            //agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate : (payDate != null) ? payDate.Date() : null;//(milestoneName != '' && (milestoneName.containsIgnoreCase('Immediate') || milestoneName.containsIgnoreCase('On or Before'))) ? scheduledItem.SPDate : (payDate != null) ? payDate.Date() : null;
                            agreementPPLineItem.Payment_Milestone__c = scheduledItem.SPPayment_Milestone;
                            agreementPPLineItem.Sales_Booking__c = salesbookingId;
                            agreementPPLineItemsUpsertList.add(agreementPPLineItem);
                        }else if(!mapOfAggregatedPLI.containsKey(scheduledItem.aggregatedPaymentLineItemId) && scheduledItem.aggregatedPaymentLineItemId == null){
                            Aggregated_Payment_Line_Item__c agreementPPLineItem = new Aggregated_Payment_Line_Item__c();    agreementPPLineItem.Installment__c = scheduledItem.SPName;     agreementPPLineItem.Percent__c = scheduledItem.SPPercent;    agreementPPLineItem.Due_Type__c = scheduledItem.DueType;
                            if((milestoneIdToName.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToName.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Immediate'))){
                                agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate :  System.today();
                                todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                                system.debug('inside immediate => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                            }else if((milestoneIdToName.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToName.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Due On'))){
                                agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate : (todaysDateForAggregated != null) ? todaysDateForAggregated.addMonths(1) : null;
                                todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                                system.debug('inside due on => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                            }else{
                                agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate :  (payDate != null) ?  payDate.Date() : null ;
                            }
                            //agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate : (payDate != null) ? payDate.Date() : null;//(milestoneName != '' && (milestoneName.containsIgnoreCase('Immediate') || milestoneName.containsIgnoreCase('On or Before'))) ? scheduledItem.SPDate : (payDate != null) ? payDate.Date() : null;
                            agreementPPLineItem.Payment_Milestone__c = scheduledItem.SPPayment_Milestone;  agreementPPLineItem.Sales_Booking__c = salesbookingId;      agreementPPLineItemsUpsertList.add(agreementPPLineItem);
                        }
                    }
                }
                //preparing set of id which has to be remove from the Aggregated_Payment_Line_Item__c object
                if(mapOfAggregatedPLI.values().size() > 0){
                    for(Aggregated_Payment_Line_Item__c item : mapOfAggregatedPLI.values()) {
                        if(!updatedIds.contains(item.Id)) {
                            itemsToRemove.add(item);
                        }
                    }
                }
                //removing Aggregated_Payment_Line_Item__c which are removed from the 'selectedPaymentPlanModificationsAtSalesBooking' component
                if(itemsToRemove.size() > 0){
                    DELETE itemsToRemove;
                }
                //upsert Aggregated_Payment_Line_Item__c
                if(agreementPPLineItemsUpsertList.size() > 0){
                    UPSERT agreementPPLineItemsUpsertList;
                }
                //updating units here
                List<Customer_Unit_Other_Charges__c> customerUnitOCList = new List<Customer_Unit_Other_Charges__c>();
                for(InventoryBookingController.selectedInventoriesWrapper unit : updatedUnitList){
                    Customer_Unit__c custUnit = new Customer_Unit__c(id = unit.selectedUnit.Id);                    custUnit.Token_Amount_Number__c = unit.newTokenAmount;
                    // custUnit.Token_Amount_Paid_Date__c = Date.today();
                    custUnit.Discount__c = (unit.selectedUnit.Inventory__r.Applicable_Discoount__c != null &&  Integer.valueOf(unit.selectedUnit.Inventory__r.Applicable_Discoount__c) != 0) ? unit.selectedUnit.Inventory__r.Applicable_Discoount__c : 0;
                    custUnit.Discount_Amount_Number__c = (unit.discountAmount != null) ? unit.discountAmount : 0; custUnit.Other_Charges_Number__c = (unit.otherCharges != null) ? unit.otherCharges : 0;
                    custUnit.Selling_Price_Number__c = (unit.sellingPrice != null) ? unit.sellingPrice : 0;custUnit.Registration_Fees_Number__c = (unit.regisFees != null) ? unit.regisFees : 0;
                    custUnit.Registration_Fees_with_VAT__c = (unit.regFeesWithVatRate != null) ?  unit.regFeesWithVatRate : custUnit.Registration_Fees_Number__c ;
                    custUnit.VAT_Amount__c = (unit.vatAmount != null) ? unit.vatAmount : 0;   custUnit.VAT_Rate__c = (unit.vatRate != null) ? unit.vatRate : 0;       custUnit.Net_Amount_Number__c =(unit.netAmount != null) ? unit.netAmount : 0; 
                    
                    //*************************** */
                    if(unit.listOfOtherCharges != null && unit.listOfOtherCharges.size() > 0){                        customerUnitOCList.addAll(prepareUnitLevelOtherCharges(unit.listOfOtherCharges));
                    }
                    unitList.add(custUnit);
                }
                if(unitList.size() > 0){                    update unitList;
                }
                //updating Customer_Unit_Other_Charges__c here
                if(customerUnitOCList.size() > 0){                    update customerUnitOCList;
                }
                //retrieving all the Customer_Unit__c of selected salesbooking and preparing map id to Customer_Unit__c
                Map<Id,Customer_Unit__c> mapOfIdToCustomerUnit = new Map<Id,Customer_Unit__c>([select id,Sales_Booking__c,Customer_Unit_Code__c,Name,Selling_Price_Number__c,Net_Amount_Number__c from Customer_Unit__c where Sales_Booking__c =: salesBookingId]);
                //retrieving all the Selected_Payment_Plan__c of retrieved Customer_Unit__c and preparing map id to Selected_Payment_Plan__c
                Map<Id,Selected_Payment_Plan__c> mapOfIdToSelectedPP = new Map<Id,Selected_Payment_Plan__c>([select id,name,Sales_Booking__c,Customer_Unit__c  from Selected_Payment_Plan__c where Customer_Unit__c  IN : mapOfIdToCustomerUnit.keySet()]);
                //retrieving all the Payment_Line_Item__c  of retrieved Selected_Payment_Plan__c and preparing map of id to Payment_Line_Item__c
                Map<Id,Payment_Line_Item__c> mapOfIdToPaymentLineItems = new Map<Id,Payment_Line_Item__c>([select id,name,Selected_Payment_Plan__c,Percent__c,Milestone__r.Milestone_Event__c,Aggregated_Payment_Line_Item__c from Payment_Line_Item__c where Selected_Payment_Plan__c IN : mapOfIdToSelectedPP.keySet()]);
                Map<Id,List<Payment_Line_Item__c>> aggrementIdToPPLIListMap = new Map<Id,List<Payment_Line_Item__c>>();
                List<Payment_Line_Item__c> paymentLineItemsToBeUpdate = new List<Payment_Line_Item__c>();
                Set<Id> aggregatedIds = new Set<Id>();
                for(Payment_Line_Item__c payplanLI : [select id,name,Selected_Payment_Plan__c,Percent__c,Milestone__r.Milestone_Event__c,Aggregated_Payment_Line_Item__c,Selected_Payment_Plan__r.Customer_Unit__c from Payment_Line_Item__c where Selected_Payment_Plan__c IN : mapOfIdToSelectedPP.keySet()]){
                    if(aggrementIdToPPLIListMap.containsKey(payplanLI.Aggregated_Payment_Line_Item__c)){
                        aggrementIdToPPLIListMap.get(payplanLI.Aggregated_Payment_Line_Item__c).add(payplanLI);
                    }else{
                        aggrementIdToPPLIListMap.put(payplanLI.Aggregated_Payment_Line_Item__c,new List<Payment_Line_Item__c>());
                        aggrementIdToPPLIListMap.get(payplanLI.Aggregated_Payment_Line_Item__c).add(payplanLI);
                    }
                }
                for(Aggregated_Payment_Line_Item__c aggrement: agreementPPLineItemsUpsertList){
                    system.debug('agreement.Id ==> ' + aggrement.Id);
                    aggregatedIds.add(aggrement.Id);
                    if(aggrementIdToPPLIListMap.containsKey(aggrement.Id)){
                        for(Payment_Line_Item__c ppli : aggrementIdToPPLIListMap.get(aggrement.Id)){
                            Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(id = ppli.Id);
                            paymentLineItem.Installment__c = aggrement.Installment__c;
                            paymentLineItem.Aggregated_Payment_Line_Item__c = aggrement.Id;
                            paymentLineItem.Due_Amount_Number__c = (mapOfIdToCustomerUnit.containsKey(ppli.Selected_Payment_Plan__r.Customer_Unit__c) && aggrement.Percent__c != null) ? (mapOfIdToCustomerUnit.get(ppli.Selected_Payment_Plan__r.Customer_Unit__c).Selling_Price_Number__c * aggrement.Percent__c) / 100 : 0;//(unitprice != null && paySchedule.SPPercent != null) ? ((unitprice * paySchedule.SPPercent) / 100) : 0;
                            paymentLineItem.Payment_Date__c = (aggrement.Payment_Date__c != null) ? aggrement.Payment_Date__c: null;
                            paymentLineItem.Milestone__c = aggrement.Payment_Milestone__c;
                            paymentLineItem.Percent__c = aggrement.Percent__c;
                            paymentLineItem.Due_Type__c = aggrement.Due_Type__c;
                            paymentLineItemsToBeUpdate.add(paymentLineItem);
                        }
                    }else{
                        for(Selected_Payment_Plan__c spp : mapOfIdToSelectedPP.values()){
                            Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c();   paymentLineItem.Installment__c = aggrement.Installment__c;   paymentLineItem.Aggregated_Payment_Line_Item__c = aggrement.Id;   paymentLineItem.Selected_Payment_Plan__c = spp.Id;
                            paymentLineItem.Due_Amount_Number__c = (mapOfIdToCustomerUnit.containsKey(spp.Customer_Unit__c) && aggrement.Percent__c != null) ? (mapOfIdToCustomerUnit.get(spp.Customer_Unit__c).Selling_Price_Number__c * aggrement.Percent__c) / 100 : 0;//(unitprice != null && paySchedule.SPPercent != null) ? ((unitprice * paySchedule.SPPercent) / 100) : 0;
                            paymentLineItem.Payment_Date__c = (aggrement.Payment_Date__c != null) ? aggrement.Payment_Date__c: null;  paymentLineItem.Milestone__c = aggrement.Payment_Milestone__c;    paymentLineItem.Percent__c = aggrement.Percent__c;  paymentLineItem.Due_Type__c = aggrement.Due_Type__c;
                            paymentLineItemsToBeUpdate.add(paymentLineItem);
                        }
                        
                    }
                    
                }
                //upserting payment line items
                if(paymentLineItemsToBeUpdate.size() > 0){
                    UPSERT paymentLineItemsToBeUpdate;
                }
                //preparing  Payment_Line_Item__c to remove
                system.debug('itemsToRemove ==> ' + itemsToRemove);
                List<Payment_Line_Item__c> paymentLineItemsToRemove = [select id,name,Selected_Payment_Plan__c,Percent__c,Milestone__r.Milestone_Event__c,Aggregated_Payment_Line_Item__c from Payment_Line_Item__c where Aggregated_Payment_Line_Item__c NOT IN : aggregatedIds AND Selected_Payment_Plan__c IN : mapOfIdToSelectedPP.keySet()];
                system.debug('paymentLineItemsToRemove ==> ' + paymentLineItemsToRemove);
                //removing Payment_Line_Item__c
                if(paymentLineItemsToRemove.size() > 0){
                    DELETE paymentLineItemsToRemove;
                }
                system.debug('mapOfIdToPaymentLineItems size ==> ' + mapOfIdToPaymentLineItems.values().size());
                return 'success';
            }else{ return creatingNewUnitPaymentPlan(updatedPaymentPlanLineItems , salesbookingId ,  updatedUnitList ,  isChangePaymentPlan ,  isAmendPlan , selectedPPId);
            }
        }catch(Exception e) {
            system.debug('e.getMessage() ==> ' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static string creatingNewUnitPaymentPlan(List<scheduledPPForSelectedPaymentPlanWrapper> updatedPaymentPlanLineItems , String salesbookingId , List<InventoryBookingController.selectedInventoriesWrapper> updatedUnitList , Boolean isChangePaymentPlan , Boolean isAmendPlan , String selectedPPId){
        try {
            /* list of map and lists declaration here */
            List<Aggregated_Payment_Line_Item__c> agreementPPLineItemsUpsertList = new List<Aggregated_Payment_Line_Item__c>();
            Map<Id,Decimal> selectedPaymentPlanIds = new Map<Id,Decimal>();

            //delete all the old aggregated payment line items for the existing booking
            List<Aggregated_Payment_Line_Item__c> paymentItemsToBeDelete = [SELECT id,Sales_Booking__c from Aggregated_Payment_Line_Item__c where Sales_Booking__c =: salesbookingId];
            if(paymentItemsToBeDelete.size() > 0){                DELETE paymentItemsToBeDelete;
            }

            //preparing MAP for UI payment scheduled line items milestoneIdToMilestoneDays
            Map<Id,Decimal> milestoneIdToMilestoneDays = new Map<Id,Decimal>();
            Map<Id,Decimal> milestoneIdToMilestoneMonths = new Map<Id,Decimal>();
            Map<Id,String> milestoneIdToMilestoneName = new map<Id,String>();
            Map<String,String> milestoneIdToEventType = new Map<String,String>();
            for(Payment_Milestones__c payMS : [select id,Days__c,name,Milestone_Event__c,Event_Type__c,Months__c from Payment_Milestones__c]){
                milestoneIdToEventType.put(payMS.Id , payMS.Event_Type__c);
                milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
                milestoneIdToMilestoneMonths.put(payMS.Id, payMS.Months__c);
                milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
                
            }
            // preparing map for payment milestone id to name for milestone name immadiate
            Map<Id,String> milestoneIdToName = new Map<Id,String>();
            for(Payment_Milestones__c payMS : [SELECT id,Milestone_Event__c,Type__c from Payment_Milestones__c]){
                if(!milestoneIdToName.containsKey(payMS.Id)){
                    milestoneIdToName.put(payMS.Id, payMS.Milestone_Event__c);
                }
            }
            //Create new aggregated payment line items
            Date todaysDateForAggregated;
            Sales_Booking__c createdSalesBooking = [SELECT id,createdDate from Sales_Booking__c where id =: salesBookingID];
            for(scheduledPPForSelectedPaymentPlanWrapper scheduledItem : updatedPaymentPlanLineItems){
                DateTime payDate;// = (numberOfMilestonePaymentDays != null) ? createdSalesBooking.createdDate + numberOfMilestonePaymentDays : null;
                if(milestoneIdToEventType.containsKey(scheduledItem.SPPayment_Milestone)){
                    if((milestoneIdToName.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToName.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('BOOKING DATE'))){
                        if(milestoneIdToEventType.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Months')){
                            Integer numberOfMonths = (milestoneIdToMilestoneMonths.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToMilestoneMonths.get(scheduledItem.SPPayment_Milestone) != null) ? (Integer) milestoneIdToMilestoneMonths.get(scheduledItem.SPPayment_Milestone) : 0;
                            payDate = createdSalesBooking.createdDate.addMonths(NumberOfMonths);
                        }else if(milestoneIdToEventType.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Days')){
                            Integer numberOfDays = (milestoneIdToMilestoneDays.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToMilestoneDays.get(scheduledItem.SPPayment_Milestone) != null) ? (Integer) milestoneIdToMilestoneDays.get(scheduledItem.SPPayment_Milestone) : 0;
                            payDate = createdSalesBooking.createdDate.addDays(numberOfDays);
                        }
                    }
                }
                Aggregated_Payment_Line_Item__c agreementPPLineItem = new Aggregated_Payment_Line_Item__c();
                agreementPPLineItem.Installment__c = scheduledItem.SPName;
                agreementPPLineItem.Percent__c = scheduledItem.SPPercent;
                agreementPPLineItem.Due_Type__c = scheduledItem.DueType;
                if((milestoneIdToName.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToName.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Immediate'))){
                    agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate :  System.today();
                    todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                    system.debug('inside immediate => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                }else if((milestoneIdToName.containsKey(scheduledItem.SPPayment_Milestone) && milestoneIdToName.get(scheduledItem.SPPayment_Milestone).containsIgnoreCase('Due On'))){
                    agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate : (todaysDateForAggregated != null) ? todaysDateForAggregated.addMonths(1) : null;
                    todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                    system.debug('inside due on => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                }else{ agreementPPLineItem.Payment_Date__c = (scheduledItem.SPDate != null) ? scheduledItem.SPDate :  (payDate != null) ?  payDate.Date() : null ;
                }
                agreementPPLineItem.Payment_Milestone__c = scheduledItem.SPPayment_Milestone;
                //agreementPPLineItem.Payment_Milestone_Arabic__c = scheduledItem.MilestoneArabicName;
                agreementPPLineItem.Sales_Booking__c = salesbookingId;
                agreementPPLineItemsUpsertList.add(agreementPPLineItem);
            }
            if(agreementPPLineItemsUpsertList.size() > 0){
                INSERT agreementPPLineItemsUpsertList;
            }

            //updating units here
            List<Customer_Unit_Other_Charges__c> customerUnitOCList = new List<Customer_Unit_Other_Charges__c>();
            List<Customer_Unit__c> unitList = new List<Customer_Unit__c>();
            for(InventoryBookingController.selectedInventoriesWrapper unit : updatedUnitList){
                Customer_Unit__c custUnit = new Customer_Unit__c(id = unit.selectedUnit.Id);
                custUnit.Token_Amount_Number__c = unit.newTokenAmount;
                // custUnit.Token_Amount_Paid_Date__c = Date.today();
                custUnit.Discount__c = (unit.selectedUnit.Inventory__r.Applicable_Discoount__c != null &&  Integer.valueOf(unit.selectedUnit.Inventory__r.Applicable_Discoount__c) != 0) ? unit.selectedUnit.Inventory__r.Applicable_Discoount__c : 0;
                custUnit.Discount_Amount_Number__c = (unit.discountAmount != null) ? unit.discountAmount : 0;
                // unit.Status__c = (tokenPaymentDetails.fileData != null || tokenPaymentDetails.eoiReferenceNumber != null) ? 'Reserved' : 'Pre-Reserved';
                custUnit.Other_Charges_Number__c = (unit.otherCharges != null) ? unit.otherCharges : 0;
                custUnit.Selling_Price_Number__c = (unit.sellingPrice != null) ? unit.sellingPrice : 0;//(proceedDataWrapper.discountedPercentage != null &&  Integer.valueOf(proceedDataWrapper.discountedPercentage) != 0) ? proceedDataWrapper.inventory.Unit_Price_Number__c - unit.Discount_Amount_Number__c : proceedDataWrapper.inventory.Unit_Price_Number__c;//proceedDataWrapper.inventory.Unit_Price_Number__c - (proceedDataWrapper.inventory.Unit_Price_Number__c * proceedDataWrapper.discountedPercentage)/100 
                custUnit.Registration_Fees_Number__c = (unit.regisFees != null) ? unit.regisFees : 0;
                custUnit.Registration_Fees_with_VAT__c = (unit.regFeesWithVatRate != null) ?  unit.regFeesWithVatRate : custUnit.Registration_Fees_Number__c ;
                custUnit.VAT_Amount__c = (unit.vatAmount != null) ? unit.vatAmount : 0;
                custUnit.VAT_Rate__c = (unit.vatRate != null) ? unit.vatRate : 0;
                custUnit.Net_Amount_Number__c =(unit.netAmount != null) ? unit.netAmount : 0; 
                
                //*************************** */
                if(unit.listOfOtherCharges != null && unit.listOfOtherCharges.size() > 0){  customerUnitOCList.addAll(prepareUnitLevelOtherCharges(unit.listOfOtherCharges));
                }
                unitList.add(custUnit);
            }
            if(unitList.size() > 0){
                update unitList;
            }
            //updating Customer_Unit_Other_Charges__c here
            if(customerUnitOCList.size() > 0){                update customerUnitOCList;
            }

            //retrieving all the Customer_Unit__c of selected salesbooking and preparing map id to Customer_Unit__c
            Map<Id,Customer_Unit__c> mapOfIdToCustomerUnit = new Map<Id,Customer_Unit__c>([select id,Sales_Booking__c,Customer_Unit_Code__c,Name,Selling_Price_Number__c,Net_Amount_Number__c from Customer_Unit__c where Sales_Booking__c =: salesBookingId]);
            //retrieving all the Selected_Payment_Plan__c of retrieved Customer_Unit__c and preparing map id to Selected_Payment_Plan__c
            Map<Id,Selected_Payment_Plan__c> mapOfIdToSelectedPP = new Map<Id,Selected_Payment_Plan__c>([select id,name,Sales_Booking__c,Customer_Unit__c,Is_Active__c   from Selected_Payment_Plan__c where Customer_Unit__c  IN : mapOfIdToCustomerUnit.keySet() AND Is_Active__c  = true]);

            //Preparing list of Selected_Payment_Plan__c to update
            List<Selected_Payment_Plan__c> selectedPPToBeUpdate = new List<Selected_Payment_Plan__c>();            for(Selected_Payment_Plan__c pp : mapOfIdToSelectedPP.values()){  pp.Is_Active__c = false;                selectedPPToBeUpdate.add(pp);
            }
            if(selectedPPToBeUpdate.size() > 0){ UPDATE selectedPPToBeUpdate;
            }

            //fetching max version of unit payment plan
            for (AggregateResult ar : [SELECT Customer_Unit__c,MAX(Version__c) maxVersion FROM Selected_Payment_Plan__c 
                                            where Customer_Unit__c  IN : mapOfIdToCustomerUnit.keySet() GROUP BY Customer_Unit__c] ) { selectedPaymentPlanIds.put((Id) ar.get('Customer_Unit__c') , (Decimal) ar.get('maxVersion'));
            }

            //creating new unit payment plan here
            List<Selected_Payment_Plan__c> selectedPPList = new List<Selected_Payment_Plan__c>();    Map<Id,Customer_Unit__c> selectedPPIdToCustomerUnitMap = new Map<Id,Customer_Unit__c>();
            if(unitList.size() > 0){
                for(Customer_Unit__c cu : unitList){
                    Selected_Payment_Plan__c sPaymentPlan  = new Selected_Payment_Plan__c();sPaymentPlan.Sales_Booking__c = salesBookingId;  sPaymentPlan.Customer_Unit__c = cu.Id;  sPaymentPlan.Payment_Plan__c = selectedPPId;
                    sPaymentPlan.Is_Active__c = true;    sPaymentPlan.Version__c = (selectedPaymentPlanIds.containsKey(cu.Id)) ? selectedPaymentPlanIds.get(cu.Id)+1 : 1;  selectedPPList.add(sPaymentPlan);
                }
                if(selectedPPList.size() > 0){ insert selectedPPList;
                }
            }
            if(selectedPPList.size() > 0){List<Payment_Line_Item__c> paymentLineItemsToBeInsert = new List<Payment_Line_Item__c>();
                for(Selected_Payment_Plan__c sPaymentPlan : selectedPPList){
                    if(agreementPPLineItemsUpsertList.size() > 0){
                        for(Aggregated_Payment_Line_Item__c agglineItems : agreementPPLineItemsUpsertList){
                            Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c();  paymentLineItem.Aggregated_Payment_Line_Item__c = agglineItems.Id;    paymentLineItem.Selected_Payment_Plan__c = sPaymentPlan.Id;   paymentLineItem.Installment__c = agglineItems.Installment__c;
                            paymentLineItem.Due_Amount_Number__c = (mapOfIdToCustomerUnit.containsKey(sPaymentPlan.Customer_Unit__c) && mapOfIdToCustomerUnit.get(sPaymentPlan.Customer_Unit__c).Selling_Price_Number__c != null && agglineItems.Percent__c != null) ? (mapOfIdToCustomerUnit.get(sPaymentPlan.Customer_Unit__c).Selling_Price_Number__c * agglineItems.Percent__c)/100 : 0;
                            //paymentLineItem.Payment_Milestone_Arabic__c = agglineItems.Payment_Milestone_Arabic__c;
                            paymentLineItem.Milestone__c = agglineItems.Payment_Milestone__c;  paymentLineItem.Percent__c = agglineItems.Percent__c;  paymentLineItem.Due_Type__c = agglineItems.Due_Type__c;    paymentLineItem.Payment_Date__c = (agglineItems.Payment_Date__c != null) ? agglineItems.Payment_Date__c : null;paymentLineItemsToBeInsert.add(paymentLineItem);
                        }
                    }
                }
                if(paymentLineItemsToBeInsert.size() > 0){                    INSERT paymentLineItemsToBeInsert;
                }
            }
            return 'success';
        } catch (Exception e) {
            system.debug('error at line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }
    public static List<Customer_Unit_Other_Charges__c> prepareUnitLevelOtherCharges(List<InventoryBookingController.OtherChargesWrapper> otherChargesList){
        List<Customer_Unit_Other_Charges__c> otherChargeList = new List<Customer_Unit_Other_Charges__c>();
        for(InventoryBookingController.OtherChargesWrapper oc : otherChargesList){
            Customer_Unit_Other_Charges__c unitOC = new Customer_Unit_Other_Charges__c(id = oc.chargesId);            unitOC.Amount__c = oc.chargesAmount;            otherChargeList.add(unitOC);
        }
        return otherChargeList;
    }
    public class PaymentLineItemUpdateWrapper {
        @AuraEnabled public List<String> paymentLineItemIds { get; set; }
        @AuraEnabled public Map<String, Object> fieldsToUpdate { get; set; }
        
        public PaymentLineItemUpdateWrapper() {
            paymentLineItemIds = new List<String>();
            fieldsToUpdate = new Map<String, Object>();
        }
    }
    public class dropdownOptionsWrapper{
        @AuraEnabled public String label{get;set;}
        @AuraEnabled public String value{get;set;}
    }
    public class scheduledPPLineItemsAndBookedUnitParentWrapper{
        @AuraEnabled public List<scheduledPPForSelectedPaymentPlanWrapper> scheduledPPForSelectedPaymentPlanWrapper{get;set;}
        @AuraEnabled public List<InventoryBookingController.selectedInventoriesWrapper> bookedUnitWrapper{get;set;}
        @AuraEnabled public Boolean isRequestForCorrection{get;set;}
    }
    public class scheduledPPForSelectedPaymentPlanWrapper{
        @AuraEnabled public Id aggregatedPaymentLineItemId{get;set;}//added by navneet
        @AuraEnabled public Integer index{get;set;}
        @AuraEnabled public Date SPDate{get;set;}
        @AuraEnabled public string SPName{get;set;}
        @AuraEnabled public Decimal SPPercent{get;set;}
        @AuraEnabled public Id SPPayment_Milestone{get;set;}
        @AuraEnabled public Decimal milestoneDays{get;set;}
        @AuraEnabled public Boolean isDisabled{get;set;}
        @AuraEnabled public string DueType{get;set;}
        @AuraEnabled public string MilestoneArabicName{get;set;}
        @AuraEnabled public List<dropdownOptionsWrapper> listOfMileStones{get;set;}
        @AuraEnabled public List<dropdownOptionsWrapper> listOfDueTypes{get;set;}
        @AuraEnabled public Boolean isDLDApplied{get;set;}
        @AuraEnabled public Boolean isInvoiceGenerated{get;set;}
        @AuraEnabled public Id paymentPlanLineItemId{get;set;}
        @AuraEnabled public Boolean isMonthlyInstallmentPlan{get;set;}

    }

}