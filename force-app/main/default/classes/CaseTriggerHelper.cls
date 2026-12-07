//History Log
//version-2---> pruthvi--Email-to-case--> Bitrix: 23950
//version-3 --> pruthvi --case recordtype change based on the assigned queue --> Bitrix:26944

public class CaseTriggerHelper {
    public static final String DELIMATOR = '';

    public static void generateBooking(Map<Id, Case> caseMap, Map<Id, Case> oldCaseMap){
        Set<Id> salesBookingIds = new Set<Id>();
        Set<Id> inventoryIds = new Set<Id>();
        List<Id> eligibleCaseIds = new List<Id>();
        Map<Id, Sales_Booking__c> salebookingMap;
        Map<Id, Inventory__c> inventoryMap;

        Set<Id> cuIds = new Set<Id>();
        Id recordTypeId = Schema.getGlobalDescribe().get('Case').getDescribe().getRecordTypeInfosByDeveloperName().get('Upgrade_Downgrade').getRecordTypeId();
        for (Case itr : caseMap.values()) {
            System.debug('recordTypeId-->'+recordTypeId);
            System.debug('itr.RecordTypeId-->'+itr.RecordTypeId);
            if(itr.Status == 'Pending for SPA generation' && oldCaseMap.get(itr.Id).Status != itr.Status && itr.RecordTypeId == recordTypeId){
                System.debug('Inside if-->');
                /* if(itr.Sales_Booking__c != null)
                    salesBookingIds.add(itr.Sales_Booking__c); */
                if(itr.Existing_Customer_Unit__c != null)
                    cuIds.add(itr.Existing_Customer_Unit__c);
                if(itr.Inventory__c != null)
                    inventoryIds.add(itr.Inventory__c);
                eligibleCaseIds.add(itr.Id);
            }
        }
        
        if(!eligibleCaseIds.isEmpty()) {

        
            Map<Id, Customer_Unit__c> customerUnitMap = new Map<Id, Customer_Unit__c>([
                SELECT Id, Name, Sales_Booking__c FROM Customer_Unit__c WHERE Id IN :cuIds
            ]);
            Map<Id, Id> cuIdToSBId = new Map<Id, Id>();
            for (Customer_Unit__c itr : customerUnitMap.values()) {
                if(itr.Sales_Booking__c != null){
                    salesBookingIds.add(itr.Sales_Booking__c);
                    cuIdToSBId.put(itr.Id, itr.Sales_Booking__c);
                }
            }
            salebookingMap = new Map<Id, Sales_Booking__c>([
                SELECT Id, Name, Lead__c, KYC_Done_Date__c, Booking_Type__c, List_of_Units__c FROM Sales_Booking__c WHERE Id IN :salesBookingIds
            ]);
            inventoryMap = new Map<Id, Inventory__c>([
                SELECT Id, Name,
                        Project__c, Project__r.Name, Unit_Name__c, No_of_Bedrooms__c,
                        Unit_Price_Number__c, Building__c, Applicable_Discoount__c,
                        Usage_Type__c, Apartment_Type__c, Parking_slot__c,
                        Saleable_Area_sq_ft__c, Saleable_Area_sqmt__c,
                        Unit_Code__c, Token_Amount_Number__c
                FROM Inventory__c
                WHERE Id IN :inventoryIds
            ]);

            Set<Id> buildingIds = new Set<Id>();
            Set<Id> projectIds = new Set<Id>();
            for(Inventory__c itr : inventoryMap.values()){
                if(itr.Building__c != null) buildingIds.add(itr.Building__c);
                if(itr.Project__c != null) projectIds.add(itr.Project__c);
            }

            List<Other_Charges__c> otherCharges = [SELECT Id, Project__c, Project__r.Name, Calculation_Type__c, Charges_Name__c, Default_Flag__c, Discount__c, Discount_Price_Number__c, Net_Price__c, Price_Number__c, Rate__c FROM Other_Charges__c WHERE Project__c = :projectIds];
            List<Transaction_Type__c> transactionTypes = [SELECT Id, Project__c, Project__r.Name, Memo_Line_Name__c, Usage_Type__c, VAT_Code__c, VAT_Rate__c, AR_Transaction_Type_Name__c, Billing_Line__c FROM Transaction_Type__c WHERE Project__c = :projectIds];

            Map<Id, List<Other_Charges__c>> projectIdToOtherCharges = new Map<Id, List<Other_Charges__c>>();
            Map<String, Other_Charges__c> otherChargesMap = new Map<String, Other_Charges__c>();
            Map<String, Transaction_Type__c> transactionTypeMap = new Map<String, Transaction_Type__c>();
            for (Transaction_Type__c itr : transactionTypes) {
                transactionTypeMap.put(itr.Project__r.Name+DELIMATOR+itr.Memo_Line_Name__c+DELIMATOR+itr.Usage_Type__c, itr);
                transactionTypeMap.put(itr.Project__r.Name+DELIMATOR+itr.Memo_Line_Name__c, itr);
            }
            for (Other_Charges__c itr : otherCharges) {
                otherChargesMap.put(itr.Project__r.Name+DELIMATOR+itr.Charges_Name__c, itr);
                if(projectIdToOtherCharges.containsKey(itr.Project__c))
                    projectIdToOtherCharges.get(itr.Project__c).add(itr);
                else    projectIdToOtherCharges.put(itr.Project__c, new List<Other_Charges__c> {itr});
            }

            try {
                
                System.debug('projectIdToOtherCharges: '+JSON.serialize(projectIdToOtherCharges));
            } catch (Exception e) {
                System.debug('projectIdToOtherCharges: '+e.getMessage());
            }

            Map<Id, Id> buildingToActivePaymentPlans = new Map<Id, Id>();
            Map<Id, Payment_Plan__c> oldpaymentPlanMap = new Map<Id, Payment_Plan__c>([
                SELECT Id, Active__c, Building__c, Name, Project__c,
                    (
                        SELECT Id, Date__c, Discount__c, Due_Type__c,
                            Installment__c, Installment_Description__c, Forecast_Payment_Date__c,
                            Milestone_Event_Arabic__c, Milestone_Event__c,
                            Name, Payment_Milestone__c, Payment_Plan__c, Percent__c
                        FROM Payment_Schedules__r
                    )
                FROM Payment_Plan__c
                WHERE Building__c IN :buildingIds AND Active__c = true
                ORDER BY CreatedDate DESC
            ]);
            for (Payment_Plan__c itr : oldpaymentPlanMap.values()) {
                if(!buildingToActivePaymentPlans.containsKey(itr.Building__c))
                    buildingToActivePaymentPlans.put(itr.Building__c, itr.Id);
            }
            Map<Id,Decimal> milestoneIdToMilestoneDays = new Map<Id,Decimal>();
            Map<Id,Decimal> milestoneIdToMilestoneMonths = new Map<Id,Decimal>();
            Map<Id,String> milestoneIdToMilestoneName = new map<Id,String>();
            Map<String,String> milestoneIdToEventType = new Map<String,String>();
            Map<Id,String> milestoneIdToName = new Map<Id,String>();
            for(Payment_Milestones__c payMS : [SELECT id,Milestone_Event__c,Type__c,Event_Type__c, Days__c, Name,Months__c FROM Payment_Milestones__c]){
                milestoneIdToEventType.put(payMS.Id , payMS.Event_Type__c);
                milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
                milestoneIdToMilestoneMonths.put(payMS.Id, payMS.Months__c);
                milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
                if(!milestoneIdToName.containsKey(payMS.Id)){
                    milestoneIdToName.put(payMS.Id, payMS.Milestone_Event__c);
                }
            }

            Map<Id, Id> oldBookingIdToNewBookingId = new Map<Id, Id>();
            List<Document__c> documentList = new List<Document__c>();
            List<Selected_Payment_Plan__c> selectedPPList = new List<Selected_Payment_Plan__c>();
            List<Payment_Line_Item__c> paymentLineItems =  new List<Payment_Line_Item__c>();
            List<Aggregated_Payment_Line_Item__c> agreementPPLineItemsList = new List<Aggregated_Payment_Line_Item__c>();
            List<Case> caseToUpdate = new List<Case>();
            List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
            List<Customer_Unit_Other_Charges__c> cuocsToInsert = new List<Customer_Unit_Other_Charges__c>();
           
            System.debug('inventoryIds: '+inventoryIds);
            System.debug('inventoryMap: '+JSON.serialize(inventoryMap));
            for (Id itr : eligibleCaseIds) {
                Case caseobj = caseMap.get(itr);
                Inventory__c inventory = inventoryMap.get(caseObj.Inventory__c);
                Sales_Booking__c oldbooking = salebookingMap.get(cuIdToSBId.get(caseobj.Existing_Customer_Unit__c));
                Sales_Booking__c booking = createSalesBooking(caseobj, inventory, oldbooking, true);
                oldBookingIdToNewBookingId.put(oldbooking.Id, booking.Id);
                List<Other_Charges__c> otherCharge = projectIdToOtherCharges.get(inventory.Project__c);
                Customer_Unit__c unit = createCustomerUnits(caseobj, booking, inventory, otherChargesMap, transactionTypeMap, true);
                Decimal totalAmount = 0;
                if (otherCharge != null) {
                for(Other_Charges__c ocItr :otherCharge){
                    Transaction_Type__c ttype = transactionTypeMap.containsKey(ocItr.Project__r.Name+DELIMATOR+ocItr.Charges_Name__c) ? transactionTypeMap.get(ocItr.Project__r.Name+DELIMATOR+ocItr.Charges_Name__c) : null;
                    Customer_Unit_Other_Charges__c cuoc = new Customer_Unit_Other_Charges__c(
                        Customer_Unit__c = unit.Id,
                        Other_Charge__c = ocItr.Id,
                        Sales_Booking__c = booking.Id,
                        Rate__c = ocItr.Rate__c,
                        Type__c = ocItr.Calculation_Type__c == '% of Basic' ? 'Percentage' : ocItr.Calculation_Type__c,
                        VAT_Rate__c =  ttype != null ? ttype.VAT_Rate__c : null,
                        Charges_Name__c = ocItr.Charges_Name__c
                    );
                    cuoc.Amount__c = ocItr.Calculation_Type__c == '% of Basic' ? ocItr.Rate__c * inventory.Unit_Price_Number__c : ocItr.Rate__c;
                    totalAmount += cuoc.Amount__c != null ? cuoc.Amount__c : 0;
                    cuocsToInsert.add(cuoc);
                }
                }
                unitsToUpdate.add( new Customer_Unit__c(Id = unit.Id, Other_Charges_Number__c = totalAmount));
                Id leadId = salebookingMap.containsKey(cuIdToSBId.get(caseobj.Existing_Customer_Unit__c)) ? oldbooking.Lead__c : null;
               /* Document__c doc1 = new Document__c();
                documentList.add(new Document__c(
                    Sales_Booking__c = booking.Id, Lead__c = leadId, Customer_Unit__c = unit.id, Document_Type__c = 'Signed SPA'
                ));
                documentList.add(new Document__c(
                    Sales_Booking__c = booking.Id, Lead__c = leadId, Customer_Unit__c = unit.id, Document_Type__c = 'Signed URRF'
                ));
                if(!documentList.isempty()) insert documentList;*/
                Selected_Payment_Plan__c sPaymentPlan  = new Selected_Payment_Plan__c();
                sPaymentPlan.Sales_Booking__c = booking.Id != null ? booking.Id : null;
                sPaymentPlan.Customer_Unit__c = unit.Id;
                sPaymentPlan.Payment_Plan__c = buildingToActivePaymentPlans.containsKey(inventory.Building__c) ? buildingToActivePaymentPlans.get(inventory.Building__c) : null;
                sPaymentPlan.Is_Active__c = true;
                sPaymentPlan.Version__c = 1;
                // unitIdToScheduledPPLineItems.put(cu.Id,inventoryIdtoListOfScheduledPPLineItems.get(cu.Inventory__c));
                selectedPPList.add(sPaymentPlan);
                if(!selectedPPList.isEmpty())    insert selectedPPList;
                if(buildingToActivePaymentPlans.containsKey(inventory.Building__c) && buildingToActivePaymentPlans.get(inventory.Building__c) != null){
                    Payment_Plan__c pp = oldpaymentPlanMap.get(buildingToActivePaymentPlans.get(inventory.Building__c));

                    for(Payment_Schedule__c pscItr : pp.Payment_Schedules__r){
                        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c();
                        paymentLineItem.Selected_Payment_Plan__c = sPaymentPlan.Id;
                        paymentLineItem.Installment__c = pscItr.Installment__c;
                        // Due_Amount_Number__c = paySchedule.percentAmount;
                       // paymentLineItem.Payment_Milestone_Arabic__c = pscItr.Milestone_Event_Arabic__c;
                        paymentLineItem.Milestone__c = pscItr.Payment_Milestone__c;
                        paymentLineItem.Percent__c = pscItr.Percent__c;
                        paymentLineItem.Due_Type__c = pscItr.Due_Type__c;
                        // Calculate the Due Amount based on Percent__c and UnitPrice__c
                        Decimal unitPrice = inventory.Unit_Price_Number__c;
                        Decimal percent = pscItr.Percent__c; 
                        Decimal dueAmount = (unitPrice * percent) / 100;
                        paymentLineItem.Due_Amount_Number__c = dueAmount;
                        Aggregated_Payment_Line_Item__c agreementPPLineItem = new Aggregated_Payment_Line_Item__c();
                        agreementPPLineItem.Installment__c = pscItr.Installment__c;
                        agreementPPLineItem.Percent__c = pscItr.Percent__c;
                        agreementPPLineItem.Due_Type__c = pscItr.Due_Type__c;

                        DateTime payDate;// = (numberOfMilestonePaymentDays != null) ? createdSalesBooking.createdDate + numberOfMilestonePaymentDays : null;
                        if(milestoneIdToEventType.containsKey(pscItr.Payment_Milestone__c)){
                            if((milestoneIdToName.containsKey(pscItr.Payment_Milestone__c) && milestoneIdToName.get(pscItr.Payment_Milestone__c).containsIgnoreCase('BOOKING DATE'))){
                                if(milestoneIdToEventType.get(pscItr.Payment_Milestone__c).containsIgnoreCase('Months')){
                                    Integer numberOfMonths = (milestoneIdToMilestoneMonths.containsKey(pscItr.Payment_Milestone__c) && milestoneIdToMilestoneMonths.get(pscItr.Payment_Milestone__c) != null) ? (Integer) milestoneIdToMilestoneMonths.get(pscItr.Payment_Milestone__c) : 0;
                                    payDate = System.today().addMonths(NumberOfMonths);
                                }else if(milestoneIdToEventType.get(pscItr.Payment_Milestone__c).containsIgnoreCase('Days')){
                                    Integer numberOfDays = (milestoneIdToMilestoneDays.containsKey(pscItr.Payment_Milestone__c) && milestoneIdToMilestoneDays.get(pscItr.Payment_Milestone__c) != null) ? (Integer) milestoneIdToMilestoneDays.get(pscItr.Payment_Milestone__c) : 0;
                                    payDate = System.today().addDays(numberOfDays);
                                }
                            }
                        }

                        Date todaysDateForAggregated;
                        if((milestoneIdToName.containsKey(pscItr.Payment_Milestone__c) && milestoneIdToName.get(pscItr.Payment_Milestone__c).containsIgnoreCase('Immediate'))){
                            agreementPPLineItem.Payment_Date__c = (pscItr.Date__c != null) ? pscItr.Date__c :  System.today();
                            todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                            system.debug('inside immediate => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                        }else if((milestoneIdToName.containsKey(pscItr.Payment_Milestone__c) && milestoneIdToName.get(pscItr.Payment_Milestone__c).containsIgnoreCase('Due On'))){
                            agreementPPLineItem.Payment_Date__c = (pscItr.Date__c != null) ? pscItr.Date__c : (todaysDateForAggregated != null) ? todaysDateForAggregated.addMonths(1) : null;
                            todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                            system.debug('inside due on => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                        }else{
                            agreementPPLineItem.Payment_Date__c = (pscItr.Date__c != null) ? pscItr.Date__c :  (payDate != null) ?  payDate.Date() : null ;
                            //system.debug('inside else => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDate => '+todaysDate);
                        }

                        Date todaysDate;
                        if((milestoneIdToName.containsKey(pscItr.Payment_Milestone__c) && milestoneIdToName.get(pscItr.Payment_Milestone__c).containsIgnoreCase('Immediate'))){
                            paymentLineItem.Payment_Date__c = (pscItr.Date__c != null) ? pscItr.Date__c :  System.today();
                            todaysDate = paymentLineItem.Payment_Date__c;
                            system.debug('inside immediate => paymentLineItem.Payment_Date__c => '+ paymentLineItem.Payment_Date__c + ' todaysDate => '+todaysDate);
                        }else if((milestoneIdToName.containsKey(pscItr.Payment_Milestone__c) && milestoneIdToName.get(pscItr.Payment_Milestone__c).containsIgnoreCase('Due On'))){
                            paymentLineItem.Payment_Date__c = (pscItr.Date__c != null) ? pscItr.Date__c :  todaysDate.addMonths(1);
                            todaysDate = paymentLineItem.Payment_Date__c;
                            system.debug('inside due on => paymentLineItem.Payment_Date__c => '+ paymentLineItem.Payment_Date__c + ' todaysDate => '+todaysDate);
                        }else{
                            paymentLineItem.Payment_Date__c = (pscItr.Date__c != null) ? pscItr.Date__c :  (payDate != null) ?  payDate.Date() : null ;
                            system.debug('inside else => paymentLineItem.Payment_Date__c => '+ paymentLineItem.Payment_Date__c + ' todaysDate => '+todaysDate);
                        }
                        agreementPPLineItem.Payment_Milestone__c = pscItr.Payment_Milestone__c;
                        agreementPPLineItem.Sales_Booking__c = booking.Id;
                        agreementPPLineItem.Version__c = 1;
                        agreementPPLineItem.Is_Active__c = true;
                        agreementPPLineItemsList.add(agreementPPLineItem);
                        paymentLineItems.add(paymentLineItem);
                    }
                }
                
                caseToUpdate.add(new Case(Id = itr, New_Customer_Unit__c = unit.Id, New_Sales_Booking__c = booking.Id));
            }

            System.debug('cuocsToInsert: '+JSON.serialize(cuocsToInsert));
            if(!cuocsToInsert.isEmpty()) insert cuocsToInsert;
            if(!paymentLineItems.isEmpty()) insert paymentLineItems;
            if(!agreementPPLineItemsList.isEmpty()) insert agreementPPLineItemsList;
            if(!unitsToUpdate.isEmpty()) update unitsToUpdate;
            
            // reattach old booking's buyers to new ones
            List<String> buyerCustomFields = getCustomFields('Buyer__c');
            // List<Buyer__c> buyers = [SELECT Id, ];
            String buyerquery = ''+
            'SELECT '+
            ' '+String.join(buyerCustomFields, ', ')+' '+
            'FROM Buyer__c '+
            'WHERE Sales_Booking__c IN (\''+String.join(salesBookingIds, '\',\'')+'\')';
            System.debug('buyerquery: '+buyerquery);

            List<Buyer__c> buyers = Database.query(buyerquery);
            List<Buyer__c> buyerstoinsert = Database.query(buyerquery);
            for(Buyer__c itr : buyers){
                // Buyer__c newBuyer = itr.clone(false, false, false, false);
                Buyer__c newBuyer = new Buyer__c();
                for(String fieldItr : buyerCustomFields){
                    if (fieldItr == 'Name') {
                        String fullName = itr.get('First_Name__c') + ' ' + itr.get('Last_Name__c');
                             newBuyer.put('Name', fullName);
                        System.debug('Name: ' + fullName);
                        } else {
                         newBuyer.put(fieldItr, itr.get(fieldItr));
                            System.debug('fieldItr, itr.get(fieldItr): ' + fieldItr + ' -> ' + itr.get(fieldItr));
                        }
                }
                // newBuyer.Id = null;
                // newBuyer.Sales_Booking__c = oldBookingIdToNewBookingId.get(itr.Sales_Booking__c);
                newBuyer.put('Sales_Booking__c', oldBookingIdToNewBookingId.get(itr.Sales_Booking__c));
                buyerstoinsert.add(newBuyer);
                System.debug('oldBookingIdToNewBookingId: '+JSON.serialize(oldBookingIdToNewBookingId));
                System.debug('oldBookingIdToNewBookingId.get(itr.Sales_Booking__c): '+oldBookingIdToNewBookingId.get(itr.Sales_Booking__c));
                System.debug('newBuyer: '+JSON.serialize(newBuyer));
            }

            if(!buyerstoinsert.isEmpty()) upsert buyerstoinsert;
            if(!caseToUpdate.isEmpty()) update caseToUpdate;
        }
    }

    public static List<String> getCustomFields(String objapiName){
        SObjectType objType = ((SObject) (Type.forName('Schema.' + objapiName).newInstance())).getSObjectType();
        Map<String, SObjectField> fieldsByName = objType.getDescribe().fields.getMap();
        List<String> customFields = new List<String>();

        for (SObjectField field : fieldsByName.values()) {
             Schema.DescribeFieldResult fieldDescribe = field.getDescribe();
            if ((fieldDescribe.isCustom() || fieldDescribe.getName() == 'Name') && (fieldDescribe.isCreateable() || fieldDescribe.isUpdateable())) {
            customFields.add(fieldDescribe.getName());
            }
        }

        // System.debug('customFields => ' + customFields);

        return customFields;
    }
    /* List<String> buyerCustomFields = CaseTriggerHelper.getCustomFields('Buyer__c');

    System.debug('buyerCustomFields: '+JSON.serialize(buyerCustomFields));
    System.debug('buyerCustomFields join: '+String.join(buyerCustomFields, ', ')); */

    public static Sales_Booking__c createSalesBooking(Case caseobj, Inventory__c inventory, Sales_Booking__c oldbooking, Boolean toInsert){
        Sales_Booking__c booking = new Sales_Booking__c();
        booking.No_of_Booked_Units__c = 1;
        booking.List_of_Units__c = inventory == null ? '' : inventory.Name;
        booking.Total_Booking_Amount_Number__c = 1;
        booking.Total_Token_Amount_Paid_Number__c = null;
        booking.Deal_Submission_Date__c = System.today();
        booking.Project__c = inventory == null ? null : inventory.Project__c;
        booking.Approval_Status__c = 'Under Approval';
        booking.Lead__c = oldbooking.Lead__c ;//'Booking Under Approval';
        booking.Account__c = caseobj != null ? caseobj.AccountId : null;
        booking.Deal_Status__c = 'Verified';
        booking.KYC_Done__c = true;
        booking.KYC_Done_Date__c = oldbooking.KYC_Done_Date__c;
        booking.Verified__c = true;
        booking.Booking_Type__c = oldbooking.Booking_Type__c;
        booking.List_of_Units__c = inventory != null ? inventory.Unit_Code__c : null;
        // booking.SPA_Status__c = '';



        if(toInsert)    insert booking;
        
        // Not fixed
        /* Approval.ProcessSubmitRequest salesbookingApprovalProcess = new Approval.ProcessSubmitRequest();
        salesbookingApprovalProcess.setComments('token amount changed');
        salesbookingApprovalProcess.setObjectId(booking.Id);
        salesbookingApprovalProcess.setSubmitterId(createdSalesBooking.OwnerId); 
        salesbookingApprovalProcess.setProcessDefinitionNameOrId('Sales_Booking_Pricing_Change_Approval');
        Approval.ProcessResult result = Approval.process(salesbookingApprovalProcess); */
        // 
        return booking;
    }

    public static Customer_Unit__c createCustomerUnits(Case caseobj, Sales_Booking__c booking, Inventory__c inventory, Map<String, Other_Charges__c> otherChargesMap, Map<String, Transaction_Type__c> transactionTypeMap, Boolean toInsert){
        Customer_Unit__c unit = new Customer_Unit__c();
        if(inventory == null)   inventory = new Inventory__c();
        unit.Sales_Booking__c = booking.Id != null ? booking.Id : null;
        unit.Inventory__c = inventory.Id;
        unit.Name = inventory.Unit_Name__c;
        unit.No_of_Bedrooms__c = inventory.No_of_Bedrooms__c != null ? Integer.valueOf(inventory.No_of_Bedrooms__c) : null; //null check added by karishma
        unit.Project__c = inventory.Project__c;
        unit.Unit_Price_Number__c = inventory.Unit_Price_Number__c;
        unit.Building__c  = inventory.Building__c;
        unit.Discount__c = inventory.Applicable_Discoount__c;
        unit.VAT_Usages_Type__c = (inventory.Usage_Type__c != null) ? inventory.Usage_Type__c : null;//(proceedDataWrapper.vatUsageType != null && proceedDataWrapper.vatUsageType != '') ? proceedDataWrapper.vatUsageType : null;
        unit.Apartment_Type__c = (inventory.Apartment_Type__c != null) ? inventory.Apartment_Type__c : null;
        unit.Parking_slot__c = (inventory.Parking_slot__c != null) ? String.valueOf(inventory.Parking_slot__c) : null;
        unit.Sellable_Area_Number_Sqft__c = (inventory.Saleable_Area_sq_ft__c != null) ? inventory.Saleable_Area_sq_ft__c : 0;
        unit.Sellable_Area_Number_SQM__c = (inventory.Saleable_Area_sqmt__c != null) ? inventory.Saleable_Area_sqmt__c : 0;
        unit.Account__c = caseobj != null ? caseobj.AccountId : null;
        unit.Status__c = 'Verified';
        unit.Token_Amount_Number__c = inventory.Token_Amount_Number__c;
        unit.Selling_Price_Number__c = inventory.Unit_Price_Number__c;

        if(otherChargesMap != null && otherChargesMap.containsKey(inventory.Project__r.Name+DELIMATOR+'Registration Fees')){
            Other_Charges__c ocfee = otherChargesMap.get(inventory.Project__r.Name+DELIMATOR+'Registration Fees');
            unit.Registration_Fees_Number__c =  ocfee.Calculation_Type__c == '% of Basic' ? ocfee.Rate__c * inventory.Unit_Price_Number__c : ocfee.Rate__c;//inv.project__r.(Other_Charges__c(Charges Name == 'Registration Fees': Calculation Type{'% of Basic' => Rate*inv.Unit_Price_Number__c, 'Amount' => Rate}))
        }
        if(transactionTypeMap != null && transactionTypeMap.containsKey(inventory.Project__r.Name+DELIMATOR+inventory.Usage_Type__c)){
            Transaction_Type__c ttype = transactionTypeMap.get(inventory.Project__r.Name+DELIMATOR+inventory.Usage_Type__c);
            unit.VAT_Amount__c =  ttype.VAT_Rate__c;
        }
        unit.Registration_Fees_Number__c = unit.Registration_Fees_Number__c == null ? 0 : unit.Registration_Fees_Number__c;
        unit.VAT_Amount__c = unit.VAT_Amount__c == null ? 0 : unit.VAT_Amount__c;
        /* 
        [SELECT Id, Project__c, Project__r.Name, Memo_Line_Name__c, Usage_Type__c, VAT_Code__c, VAT_Rate__c, AR_CM_Transaction_Type_Name__c, AR_Transaction_Type_Name__c, Billing_Line__c FROM Transaction_Type__c WHERE Project__c = 'a012600000U22alAAB']
        (Transaction_Type__c)transaction type => map {
            [Project__r.Name+'_'+Memo_Line_Name__c+'_'+Usage_Type__c, Project__r.Name+'_'+Memo_Line_Name__c],
            transaction record
        }
        vat rate = transactionMap.get(inventory.Project__r.Name+'_'+inventory.Usage_Type__c).VAT_Rate__c
        VAT_Amount__c = Registration_Fees_Number__c + vat rate;
        */
        unit.Registration_Fees_with_VAT__c =   unit.Registration_Fees_Number__c + unit.VAT_Amount__c;

        // create customer unit other charges
        // unit.Registration_Percent__c = Registration % should be picked from other charges;
        // unit.Other_Charges__c = Other charges to be stamped from other charges excluding registration fees.;
        // unit.Other_Charges_Number__c = Other charges to be stamped from other charges excluding registration fees.;

        if(toInsert)    insert unit;
        return unit;
    }
   
    public static void assignCustomer(Map<Id, Case> recordNewMap) {
        Set<String> caseEmails = new Set<String>();
        
        // Collect all email addresses from the new Cases
        for (Case cse : recordNewMap.values()) {
            if (String.isNotBlank(cse.Email__c)) {
                caseEmails.add(cse.Email__c.toLowerCase());
            }
        }
        
        if (caseEmails.isEmpty()) {
            return; // Exit if there are no emails to process
        }
        
        // Query Accounts matching the Case emails
        Map<String, Id> emailToAccountMap = new Map<String, Id>();
        for (Account acc : [SELECT Id, Email_Address__c FROM Account WHERE Email_Address__c IN :caseEmails]) {
            if (String.isNotBlank(acc.Email_Address__c)) {
                emailToAccountMap.put(acc.Email_Address__c.toLowerCase(), acc.Id);
            }
        }
        
        if (emailToAccountMap.isEmpty()) {
            return; // Exit if no matching accounts are found
        }
        
        List<Case> casesToUpdate = new List<Case>();

        // Create a separate list for updating cases
        for (Case cse : recordNewMap.values()) {
            if (String.isNotBlank(cse.Email__c) && emailToAccountMap.containsKey(cse.Email__c.toLowerCase())) {
                Case updatedCase = new Case(Id = cse.Id, AccountId = emailToAccountMap.get(cse.Email__c.toLowerCase()));
                casesToUpdate.add(updatedCase);
            }
        }
        
        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate; // Perform the update separately
        }
    }

    public static void processRefundAmount(List<Case> caseList , Map<Id,Case> oldCaseMap){
        List<Case> filteredList = new List<Case>();
        Set<Id> customerUnits = new Set<Id>();
        
        Map<String, Id> recordTypeMap = new Map<String, Id>();
        for (RecordType rt : [SELECT Id, DeveloperName FROM RecordType WHERE SObjectType = 'Case']) {
            recordTypeMap.put(rt.DeveloperName, rt.Id);
        }

        // Get the required RecordType ID dynamically
        Id targetRecordTypeId = recordTypeMap.get('Upgrade_Downgrade');
        
        for(Case caseObj :caseList){
            System.debug(oldCaseMap.get(caseObj.id).Refund_Amount__c != caseObj.Refund_Amount__c);
            System.debug(caseObj.RecordTypeId == targetRecordTypeId);
            System.debug(caseObj.Refund_Amount__c > 0);
            if(caseObj.Refund_Amount__c != null && oldCaseMap.containsKey(caseObj.id) 
               && oldCaseMap.get(caseObj.id).Refund_Amount__c != caseObj.Refund_Amount__c
               && caseObj.RecordTypeId == targetRecordTypeId && caseObj.Refund_Amount__c > 0){
                   filteredList.add(caseObj);
                   customerUnits.add(caseObj.Existing_Customer_Unit__c);
               }
        }
        Map<Id, Map<Id,List<Invoice__c>>> unitVsReceiptVsInvoices = new Map<Id,Map<Id,List<Invoice__c>>>();
        if(filteredList.size() > 0){
            
            Map<id,Receipt__c> receiptMap = new Map<Id,Receipt__c>([SELECT id,Customer_Unit__c ,Unapplied_Amount__c,Applied_Amount_Number__c
                                                                    FROM Receipt__c 
                                                                    WHERE (Receipt_Status__c = 'Available' 
                                                                           OR Receipt_Status__c = 'Partially Applied' OR Receipt_Status__c = 'Open')
                                                                    AND Customer_Unit__c IN :customerUnits]);
            
            Map<Id,Invoice__c> Invoices = new Map<Id,Invoice__c>([SELECT id,Amount_Paid__c,Customer_Unit__c 
                                                                  FROM Invoice__c 
                                                                  WHERE (Invoice_Status__c = 'Paid' OR Invoice_Status__c = 'Partially Paid')
                                                                  AND Customer_Unit__c IN :customerUnits]);
            System.debug(Invoices.keySet());
            Map<Id,Set<Id>> customerUnitVsInvoices = new Map<Id,Set<Id>>();
            for(Invoice__c invoiceObj :Invoices.values()){
                if(customerUnitVsInvoices.containsKey(invoiceObj.Customer_Unit__c)){
                    customerUnitVsInvoices.get(invoiceObj.Customer_Unit__c).add(invoiceObj.id);
                }else{
                    customerUnitVsInvoices.put(invoiceObj.Customer_Unit__c,new Set<Id>{invoiceObj.id});
                }
                
            }
            System.debug(customerUnitVsInvoices);
            Map<Id,Invoice_Item__c> items = new Map<Id,Invoice_Item__c>([SELECT id,Invoice__c,Paid_Amount__c  
                                                                         FROM Invoice_Item__c
                                                                         WHERE Invoice__c IN: Invoices.keySet()]);
            Map<Id, List<Invoice_Item__c>> invoiceIdVsInvoiceItems = new Map<Id, List<Invoice_Item__c>>();
            for(Invoice_Item__c item :items.Values()){
                if(invoiceIdVsInvoiceItems.containsKey(item.Invoice__c)){
                    List<Invoice_Item__c> invoiceItems = invoiceIdVsInvoiceItems.get(item.Invoice__c);
                    invoiceItems.add(item);
                    invoiceIdVsInvoiceItems.put(item.Invoice__c,invoiceItems);
                }else{
                    invoiceIdVsInvoiceItems.put(item.Invoice__c,new List<Invoice_Item__c>{item});
                }
            }
            
            List<Transaction__c> transactions = [SELECT id, Receipt__c,Invoice_Item__c, Invoice_Item__r.Invoice__c
                                                 FROM Transaction__c 
                                                 WHERE Receipt__c IN:receiptMap.keySet() AND Invoice_Item__c IN:items.keySet()];
            
            Map<id, List<Receipt__c>> customerUnitVsReceipt = new Map<Id,List<Receipt__c>>();
            Map<id, List<Invoice_Item__c>> receiptIdVsInvoiceItems = new Map<Id,List<Invoice_Item__c>>(); // ReceiptVsInvoiceItems
            Map<Id,Set<Id>> receiptIdVsInvoiceIds = new Map<Id,Set<Id>> (); // ReceipVsInvoice
            
            
            for(Transaction__c transactionObj :transactions){ // Get Invoice item
                if(receiptIdVsInvoiceIds.containsKey(transactionObj.Receipt__c)){
                    Set<Id> invoiceIds  = receiptIdVsInvoiceIds.get(transactionObj.Receipt__c);
                    invoiceIds.add(items.get(transactionObj.Invoice_Item__c).Invoice__c);
                }else{
                    if(items.containsKey(transactionObj.Invoice_Item__c)){
                        receiptIdVsInvoiceIds.put(transactionObj.Receipt__c,new Set<Id>{items.get(transactionObj.Invoice_Item__c).Invoice__c}); 
                    }
                    
                }
            }
            
            
            for(Transaction__c transactionObj :transactions){ // Get Invoice item
                if(receiptIdVsInvoiceItems.containsKey(transactionObj.Receipt__c)){
                    List<Invoice_Item__c> invoiceItem = receiptIdVsInvoiceItems.get(transactionObj.Receipt__c);
                    invoiceItem.add(items.get(transactionObj.Invoice_Item__c));
                }else{
                    receiptIdVsInvoiceItems.put(transactionObj.Receipt__c,new List<Invoice_Item__c>{items.get(transactionObj.Invoice_Item__c)});
                }
            }
            
            
            if(receiptMap.size() > 0){
                for(Receipt__c receipt :receiptMap.values()){ // GET RECEIPT Records
                    if(customerUnitVsReceipt.containsKey(receipt.Customer_Unit__c)){
                        LIst<Receipt__c> receiptObj = customerUnitVsReceipt.get(receipt.Customer_Unit__c);
                        receiptObj.add(receipt);
                        customerUnitVsReceipt.put(receipt.Customer_Unit__c,receiptObj);
                    }else{
                        customerUnitVsReceipt.put(receipt.Customer_Unit__c, new List<Receipt__c>{receipt});
                    }
                }
            }
            List<Transaction__c> transactionsToInsert = new  List<Transaction__c> ();
            List<Credit_Memo__c> creditMemoToInsert = New List<Credit_Memo__c>();
            List<Receipt__c> receiptToUpdate = new List<Receipt__c>();
            if(customerUnitVsReceipt.size() > 0){
                for(Case caseObj :caseList){
                    Decimal remaningAmount = caseObj.Refund_Amount__c;
                    Decimal calculatedAmount = 0;
                    if(customerUnitVsReceipt.containsKey(caseObj.Existing_Customer_Unit__c) ){
                        for(Id customerUnit :customerUnitVsReceipt.KeySet()){
                            for(Receipt__c receipt : customerUnitVsReceipt.get(customerUnit)){
                                if(receiptIdVsInvoiceIds.containsKey(receipt.id)){
                                    for(Id invId :receiptIdVsInvoiceIds.get(receipt.id)){
                                        
                                        if(invoiceIdVsInvoiceItems.containsKey(invId) && invoiceIdVsInvoiceItems.get(invId)[0].Paid_Amount__c > 0 && remaningAmount != 0){
                                            Invoice_Item__c invItemObj = invoiceIdVsInvoiceItems.get(invId)[0];
                                            System.debug(invItemObj.id);
                                            if(invItemObj.Paid_Amount__c < remaningAmount){
                                                Transaction__c transactionObj  = new Transaction__c();
                                                transactionObj.Amount_Number__c = -invItemObj.Paid_Amount__c;
                                                calculatedAmount +=  invItemObj.Paid_Amount__c;
                                                remaningAmount = remaningAmount - invItemObj.Paid_Amount__c ;
                                                transactionObj.GL_Date__c = system.today();
                                                transactionObj.Invoice_Item__c = invItemObj.id;
                                                transactionObj.Receipt__c = receipt.id;
                                                transactionsToInsert.add(transactionObj);
                                                Credit_Memo__c cm = new Credit_Memo__c();
                                                cm.Customer_Unit__c = caseObj.Existing_Customer_Unit__c;
                                                cm.Credit_Amount_Number__c = invItemObj.Paid_Amount__c;
                                                cm.Applied_Amount_Number__c = invItemObj.Paid_Amount__c;
                                                cm.Invoice__c = invId;
                                                cm.Credit_Amount_Number__c  = invItemObj.Paid_Amount__c;
                                                cm.Exchange_Rate__c = 1;
                                                creditMemoToInsert.add(cm);
                                                receipt.Customer_Unit__c = caseObj.New_Customer_Unit__c;
                                            }else if(invItemObj.Paid_Amount__c == remaningAmount){
                                                Transaction__c transactionObj  = new Transaction__c();
                                                transactionObj.Amount_Number__c = -invItemObj.Paid_Amount__c;
                                                transactionObj.Invoice_Item__c = invItemObj.id;
                                                transactionObj.Receipt__c = receipt.id;
                                                calculatedAmount += invItemObj.Paid_Amount__c;
                                                remaningAmount = invItemObj.Paid_Amount__c - remaningAmount;
                                                transactionObj.GL_Date__c = system.today();
                                                transactionsToInsert.add(transactionObj);
                                                Credit_Memo__c cm = new Credit_Memo__c();
                                                cm.Customer_Unit__c = caseObj.Existing_Customer_Unit__c;
                                                cm.Credit_Amount_Number__c = invItemObj.Paid_Amount__c;
                                                cm.Applied_Amount_Number__c = invItemObj.Paid_Amount__c;
                                                cm.Invoice__c = invId;
                                                cm.Credit_Amount_Number__c  = invItemObj.Paid_Amount__c;
                                                cm.Exchange_Rate__c = 1;
                                                creditMemoToInsert.add(cm);
                                                receipt.Customer_Unit__c = caseObj.New_Customer_Unit__c;
                                            }else{
                                                Transaction__c transactionObj  = new Transaction__c();
                                                transactionObj.Amount_Number__c = -invItemObj.Paid_Amount__c;
                                                transactionObj.Invoice_Item__c = invItemObj.id;
                                                transactionObj.Receipt__c = receipt.id;
                                                transactionObj.GL_Date__c = system.today();
                                                transactionsToInsert.add(transactionObj);
                                                Credit_Memo__c cm = new Credit_Memo__c();
                                                cm.Customer_Unit__c = caseObj.Existing_Customer_Unit__c;
                                                cm.Credit_Amount_Number__c = remaningAmount;
                                                cm.Applied_Amount_Number__c = remaningAmount;
                                                cm.Invoice__c = invId;
                                                cm.Credit_Amount_Number__c   = invItemObj.Paid_Amount__c;
                                                cm.Exchange_Rate__c = 1;
                                                calculatedAmount = invItemObj.Paid_Amount__c - remaningAmount ;
                                                remaningAmount = invItemObj.Paid_Amount__c - remaningAmount ;
                                                creditMemoToInsert.add(cm);
                                                receipt.Customer_Unit__c = caseObj.New_Customer_Unit__c;
                                            }
                                        }
                                    }
                                }
                                if(receipt.Customer_Unit__c == caseObj.New_Customer_Unit__c){
                                    receiptToUpdate.add(receipt);
                                }
                            }
                            
                        }
                    }
                }
            }
            insert creditMemoToInsert;
            insert transactionsToInsert;
            update receiptToUpdate;
        }
        
    }

    public static void syncToOracle(Map<Id, Case> newMap, Map<Id, Case> oldMap) {
            System.debug('Inside SynOracle');
            List<Id> caseIds = new List<Id>();

            Id refundRecordTypeId;
            try {
                refundRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND Name = 'Refund' LIMIT 1].Id;
                system.debug('Refund record Type Id ' + refundRecordTypeId);
            } catch (Exception e) {
                System.debug('Error fetching RecordType: ' + e.getMessage());
                return;
            }

            for (Case caseRec : newMap.values()) {
    
                if (caseRec.RecordTypeId == refundRecordTypeId) {
                    Boolean wasPreviouslyFalse = oldMap != null && oldMap.containsKey(caseRec.Id) && !oldMap.get(caseRec.Id).Sync_to_Oracle__c;
                    
                    if (caseRec.Sync_to_Oracle__c && wasPreviouslyFalse) {
                        caseIds.add(caseRec.Id);
                    }
                }
            }
            System.debug('caseIds ' + caseIds);
            if (!caseIds.isEmpty() && !System.isBatch() && !System.isFuture()) {

                System.debug('Fetching Case records with AccountId before calling Oracle Supplier class');
                
                List<Case> caseList = [SELECT Id, AccountId FROM Case WHERE Id IN :caseIds AND AccountId != NULL];

                if (!caseList.isEmpty()) {
                    System.debug('Passing cases to APCommissionHandler.CaseAccountSyncCallout: ' + caseList);
                    APCommissionHandler.CaseAccountSyncCallout(caseList);
                } else {
                    System.debug('No cases with AccountId found, skipping Oracle sync.');
                }
            }
        }
            public static void  handlePopCaseClosure(List<Case> cases,Map<Id,Case> oldMap){
        Id popRecordTypeId = Schema.getGlobalDescribe().get('Case').getDescribe().getRecordTypeInfosByDeveloperName().get('POP').getRecordTypeId();
        Id multiAllocationRecordTypeId = Schema.getGlobalDescribe().get('Case').getDescribe().getRecordTypeInfosByDeveloperName().get('Receipt_Multi_Allocation').getRecordTypeId();
        List<Case> casesInserted = new List<Case>();
        
        Map<Id,Receipt__c> receiptMap = new Map<Id,Receipt__c>();
        for(Case data:cases){
             if (data.RecordTypeId == popRecordTypeId 
                && data.IsClosed && !oldMap.get(data.Id).IsClosed &&
                data.POP_for_Multi_Allocation__c == true) {
                if (data.Receipt__c !=null)  {
                    receiptMap.put(data.Receipt__c,null);
                }
            }
        }
        
        if(receiptMap.keyset() != null && receiptMap.keyset().size() > 0) {
             receiptMap = new Map<Id,Receipt__c>([SELECT Id,Name FROM Receipt__c WHERE Id IN:receiptMap.keySet()]);
        }           
        //map<Id,Case>caseMap = new map<Id,Case>([select id,Receipt__r.Receipt_Amount_Number__c from case where Id IN:cases]);
        for(Case data:cases){
            if (data.RecordTypeId == popRecordTypeId 
                && data.IsClosed && !oldMap.get(data.Id).IsClosed &&
                data.POP_for_Multi_Allocation__c == true){
                Case caseToInsert = data.clone(false);
                caseToInsert.Origin = 'Salesforce';
                caseToInsert.Status = 'Pending for HOD Sales Approval';
                caseToInsert.RecordTypeId = multiAllocationRecordTypeId;
                caseToInsert.Parent_Case__c = data.Id;
                caseToInsert.ParentId = data.Id;
                List<Object> modiefiedJsonData = new List<Object>();
                Decimal amountToTransfer = 0.0;
                string jsonData = caseToInsert.JSON_Finance__c;
                if (jsonData == null) jsonData = caseToInsert.JSON_Data__c;
                if (jsonData !=null){
                    List<Object> rawList = (List<Object>) JSON.deserializeUntyped(jsonData);
                    for (Object rawEntry : rawList) {
                        Map<String, Object> entry = (Map<String, Object>) rawEntry;
                        entry.put('Id',data.Receipt__c);
                        entry.put('Name',receiptMap.get(data.Receipt__c)?.Name);
                        modiefiedJsonData.add(entry);
                        try{
                            amountToTransfer += Decimal.valueOf((String)entry.get('amountToTransfer'));
                        } catch(Exception e){
                            amountToTransfer += (Decimal)entry.get('amountToTransfer');
                        }
                    }
                }
                caseToInsert.Amount__c = amountToTransfer; 
                                caseToInsert.JSON_Data__c = JSON.serialize(modiefiedJsonData);
                if(!Test.isRunningTest()) {casesInserted.add(MultipleAllocationController.createCase(caseToInsert));}
            }
        }
       
    }

    // Added by Akshay
    public static void calculateAmountFinanceOnResale(List<Case> recordNewList) {
        Id assignmentRecordTypeId;
        try {
            assignmentRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Assignment').getRecordTypeId();
        } catch (Exception e) {
            System.debug('Error fetching RecordType Assignment: ' + e.getMessage());
            return;
        }
        
        Set<Id> customerUnitIds = new Set<Id>();
        List<Case> eligibleCases = new List<Case>();
        
        for (Case cs : recordNewList) {
            if (cs.RecordTypeId == assignmentRecordTypeId && cs.Existing_Customer_Unit__c != null) {
                customerUnitIds.add(cs.Existing_Customer_Unit__c);
                eligibleCases.add(cs);
            }
        }
        
        if (eligibleCases.isEmpty()) {
            return;
        }
        
        Map<Id, Customer_Unit__c> cuMap = new Map<Id, Customer_Unit__c>([
            SELECT Id, Selling_Price_Inclusive_VAT__c, Realise_Collection__c 
            FROM Customer_Unit__c 
            WHERE Id IN :customerUnitIds
        ]);
        
        for (Case cs : eligibleCases) {
            if (cuMap.containsKey(cs.Existing_Customer_Unit__c)) {
                Customer_Unit__c cu = cuMap.get(cs.Existing_Customer_Unit__c);
                
                Decimal sellingPriceVAT = cu.Selling_Price_Inclusive_VAT__c != null ? cu.Selling_Price_Inclusive_VAT__c : 0;
                Decimal realiseCollection = cu.Realise_Collection__c != null ? cu.Realise_Collection__c : 0;
                
                // Use Accelerated_Percentage__c from the Case (e.g. 15 means 15%)
                // Falls back to 0 if the field is not populated
                Decimal acceleratedRate = (cs.Accelerated_Percentage__c != null && cs.Accelerated_Percentage__c > 0)
                    ? cs.Accelerated_Percentage__c / 100
                    : 0;
                
                Decimal amountFinance = sellingPriceVAT * acceleratedRate;
                
                // Safety ceiling: Realise_Collection__c + Amount_Finance__c must not exceed Selling Price
                if ((realiseCollection + amountFinance) > sellingPriceVAT) {
                    amountFinance = sellingPriceVAT - realiseCollection;
                }
                
                // Ensure we don't set a negative amount
                if (amountFinance < 0) {
                    amountFinance = 0;
                }
                
                cs.Amount_Finance__c = amountFinance;
            }
        }
    }

    // Added by Akshay
    // Fires when a Fund Transfer Case (FT_for_Resale__c = true) is closed.
    // Performs 3 sequential actions:
    //   1. Generate Invoice for the new DP installment and apply available funds
    //   2. Find the existing Early Settlement Case for the Old SB and generate + apply invoices for its PLIs
    //   3. Generate the 15% Accelerated Tail-end Invoice and apply remaining funds
    public static void processFTCaseClosure(List<Case> newList, Map<Id, Case> oldMap) {
        System.debug('[FT Closure] Method Started. Total cases in trigger: ' + newList.size());
        Id ftRecordTypeId;
        try {
            ftRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Fund Transfer').getRecordTypeId();
        } catch (Exception e) {
            System.debug('[FT Closure] Error fetching Fund Transfer RecordType: ' + e.getMessage());
            return;
        }

        Set<Id> eligibleCaseIds = new Set<Id>();
        for (Case cs : newList) {
            // Only process cases that are: Fund Transfer, Resale-flagged, and just transitioned to Closed
            if (cs.RecordTypeId == ftRecordTypeId
                && cs.FT_for_Resale__c == true
                && cs.IsClosed == true
                && oldMap.get(cs.Id).IsClosed == false) {
                eligibleCaseIds.add(cs.Id);
            }
        }

        if (eligibleCaseIds.isEmpty()) {
            System.debug('[FT Closure] No eligible Fund Transfer cases found (Check FT_for_Resale__c and Status transition to Closed).');
            return;
        }

        System.debug('[FT Closure] Found ' + eligibleCaseIds.size() + ' eligible cases to process.');
        
        // Added By Akshay - Execute asynchronously to avoid SOQL 101 limits when triggered by Flows/Task Closure
        if (System.isFuture() || System.isBatch() || System.isQueueable()) {
            processFTCaseClosureAsync(eligibleCaseIds);
        } else {
            processFTCaseClosureFuture(eligibleCaseIds);
        }
    }
    
    @future
    public static void processFTCaseClosureFuture(Set<Id> eligibleCaseIds) {
        processFTCaseClosureAsync(eligibleCaseIds);
    }
    
    public static void processFTCaseClosureAsync(Set<Id> eligibleCaseIds) {
        // Added By Akshay - Prevent individual queueables from being spawned in a loop/multiple steps
        // This stops "Too many queueable jobs added to the queue: 2" inside this @future context.
        TransactionTriggerHelper.bypassQueueable = true;

        List<Case> eligibleCases = [
            SELECT Id, CaseNumber, New_Customer_Unit__c, Sales_Booking__c, Existing_Customer_Unit__c, Parent_Case__c
            FROM Case 
            WHERE Id IN :eligibleCaseIds
        ];

        // Added By Akshay - Include both Early Settlement record types for FT Closure
        Set<Id> earlySettlementRTIds = new Set<Id>();
        try {
            Id esDiscountRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Early_Settlement_Discount')?.getRecordTypeId();
            Id esRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Early_Settlement')?.getRecordTypeId();
            if(esDiscountRTId != null) earlySettlementRTIds.add(esDiscountRTId);
            if(esRTId != null) earlySettlementRTIds.add(esRTId);
        } catch (Exception e) {
            System.debug('[FT Closure] Error fetching Early Settlement RecordTypes: ' + e.getMessage());
        }

        for (Case ftCase : eligibleCases) {
            try {
                System.debug('[FT Closure] Processing Case: ' + ftCase.CaseNumber + ' (ID: ' + ftCase.Id + ')');
                Id newCustomerUnitId = ftCase.New_Customer_Unit__c;
                Id oldSalesBookingId = ftCase.Sales_Booking__c;
                Id existingCustomerUnitId = ftCase.Existing_Customer_Unit__c;

                System.debug('[FT Closure] Context: New CU: ' + newCustomerUnitId + ' | Old SB: ' + oldSalesBookingId + ' | Old CU: ' + existingCustomerUnitId);

                if (newCustomerUnitId == null || oldSalesBookingId == null || existingCustomerUnitId == null) {
                    System.debug('[FT Closure] Skipping FT Case ' + ftCase.Id + ' — missing required lookup fields.');
                    continue;
                }

                
                // STEP 1: Generate Invoice for the new DP installment and apply funds
                System.debug('[FT Closure] STEP 1: Looking for New DP PLIs...');
                List<Payment_Line_Item__c> dpPlis = [
                    SELECT Id, Installment__c, Due_Amount_Number__c, Payment_Date__c
                    FROM Payment_Line_Item__c
                    WHERE Selected_Payment_Plan__r.Customer_Unit__c = :newCustomerUnitId
                      AND Selected_Payment_Plan__r.Is_Active__c = true
                      AND Installment__c = 'DP'
                      AND Invoice_Generated__c = false
                    LIMIT 1
                ];

                if (!dpPlis.isEmpty()) {
                    System.debug('[FT Closure] Step 1: Found DP PLI ID: ' + dpPlis[0].Id + '. Generating Invoice...');
                    List<String> dpPliIds = new List<String>{ dpPlis[0].Id };
                    Boolean oldFlag = CreateInvoiceController.byPassQuery;
                    Map<Id, Id> dpInvoiceMap;
                    try {
                        CreateInvoiceController.byPassQuery = true;
                        dpInvoiceMap = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(dpPliIds, true);
                    } finally {
                        CreateInvoiceController.byPassQuery = oldFlag;
                    }

                    if (dpInvoiceMap != null && !dpInvoiceMap.isEmpty()) {
                        List<Invoice__c> dpInvoices = [
                            SELECT Id, Name FROM Invoice__c WHERE Id IN :dpInvoiceMap.values()
                        ];
                        List<Receipt__c> dpReceipts = [
                            SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Receipt_Date__c, Applied_Amount_Number__c
                            FROM Receipt__c
                            WHERE Customer_Unit__c = :newCustomerUnitId
                              AND (Receipt_Status__c = 'Available' OR Receipt_Status__c = 'Partially Applied' OR Receipt_Status__c = 'Open')
                              AND Unapplied_Amount__c > 0
                        ];
                        List<Credit_Memo__c> dpCreditMemos = [
                            SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Credit_Memo_Date__c, Applied_Amount_Number__c
                            FROM Credit_Memo__c
                            WHERE Customer_Unit__c = :newCustomerUnitId
                              AND Cancelled__c = false
                              AND Unapplied_Amount__c > 0
                        ];
                        if (!dpInvoices.isEmpty() && (!dpReceipts.isEmpty() || !dpCreditMemos.isEmpty())) {
                        System.debug('[FT Closure] Step 1: DP Invoices generated. Payments will be applied in Step 3.5.');
                        }
                        System.debug('[FT Closure] Step 1: DP processing complete.');
                    }
                } else {
                    // Old log (commented) — was the only action when no un-invoiced DP PLI was found
                    // System.debug('[FT Closure] Step 1: No DP PLI found or Invoice already generated.');

                    // We must still apply the Fund Transfer receipts/CMs to the already-existing DP invoice,
                    // otherwise the FT funds land on the new CU as unapplied and nothing settles the DP.
                    System.debug('[FT Closure] Step 1 (Fallback): No un-invoiced DP PLI found. Checking for existing open DP Invoice to apply FT funds...');
                    List<Invoice__c> existingDpInvoices = [
                        SELECT Id, Name
                        FROM Invoice__c
                        WHERE Customer_Unit__c = :newCustomerUnitId
                          AND Invoice_Description__c = 'DP'
                          AND Invoice_Status__c IN ('Open', 'Partially Paid')
                          AND Cancelled__c = false
                    ];
                    if (!existingDpInvoices.isEmpty()) {
                        List<Receipt__c> fallbackDpReceipts = [
                            SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Receipt_Date__c, Applied_Amount_Number__c
                            FROM Receipt__c
                            WHERE Customer_Unit__c = :newCustomerUnitId
                              AND (Receipt_Status__c = 'Available' OR Receipt_Status__c = 'Partially Applied' OR Receipt_Status__c = 'Open')
                              AND Unapplied_Amount__c > 0
                        ];
                        List<Credit_Memo__c> fallbackDpCreditMemos = [
                            SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Credit_Memo_Date__c, Applied_Amount_Number__c
                            FROM Credit_Memo__c
                            WHERE Customer_Unit__c = :newCustomerUnitId
                              AND Cancelled__c = false
                              AND Unapplied_Amount__c > 0
                        ];
                        if (!fallbackDpReceipts.isEmpty() || !fallbackDpCreditMemos.isEmpty()) {
                            System.debug('[FT Closure] Step 1 (Fallback): Existing DP Invoice found. Payments will be applied in Step 3.5.');
                        } else {
                            System.debug('[FT Closure] Step 1 (Fallback): Existing DP Invoice found but no unapplied funds on new CU to apply.');
                        }
                    } else {
                        System.debug('[FT Closure] Step 1 (Fallback): No existing open DP Invoice found either. Nothing to apply.');
                    }
                }

         
                // STEP 2: Replicate Early Settlement invoices from Old SB onto New SB
                // Requirement: "Create all Early Settlement invoices as per Old Booking — based on Early Settlement case linked with the invoice"
                System.debug('[FT Closure] STEP 2: Looking for Early Settlement invoices on Old CU via ES Case RecordType...');

                // Resolve ES Record Type IDs (same pattern used elsewhere in codebase)
                Id esDiscountRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Early_Settlement_Discount')?.getRecordTypeId();
                Id esRTId         = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Early_Settlement')?.getRecordTypeId();

                // Find ES Cases linked to the Old CU
                Set<Id> esCaseIds = new Set<Id>();
                for (Case esCase : [
                    SELECT Id FROM Case
                    WHERE Existing_Customer_Unit__c = :existingCustomerUnitId
                      AND RecordTypeId IN :new Set<Id>{esDiscountRTId, esRTId}
                      AND Status = 'Closed'
                ]) {
                    esCaseIds.add(esCase.Id);
                }

                List<Invoice__c> oldEsInvoices = new List<Invoice__c>();
                if (!esCaseIds.isEmpty()) {
                    oldEsInvoices = [
                        SELECT Id, Name, Payment_Term__c,
                               Payment_Term__r.Payment_Date__c,
                               Payment_Term__r.Due_Amount_Number__c,
                               Payment_Term__r.Installment__c
                        FROM Invoice__c
                        WHERE Customer_Unit__c = :existingCustomerUnitId
                          AND Case__c IN :esCaseIds
                          AND Reversal_Invoice__c = false
                          AND Payment_Term__c != null
                    ];
                }

                if (!oldEsInvoices.isEmpty()) {
                    System.debug('[FT Closure] Step 2: Found ' + oldEsInvoices.size() + ' Early Settlement invoices on Old CU. Matching to New SB...');

                    // Build PLI-like list from Old SB ES invoices for date+amount matching
                    List<Payment_Line_Item__c> oldEsPlis = new List<Payment_Line_Item__c>();
                    for (Invoice__c inv : oldEsInvoices) {
                        if (inv.Payment_Term__r != null) {
                            oldEsPlis.add(new Payment_Line_Item__c(
                                Id = inv.Payment_Term__c,
                                Payment_Date__c = inv.Payment_Term__r.Payment_Date__c,
                                Due_Amount_Number__c = inv.Payment_Term__r.Due_Amount_Number__c,
                                Installment__c = inv.Payment_Term__r.Installment__c
                            ));
                        }
                    }

                    if (!oldEsPlis.isEmpty()) {
                        // Match Old SB ES PLIs to New SB PLIs by Date + Amount
                        Map<Id, String> newPliToSubTypeMap = matchOldPlisToNew(oldEsPlis, newCustomerUnitId, 'Early Settlement');

                        if (!newPliToSubTypeMap.isEmpty()) {
                            List<String> esPliIds = new List<String>();
                            for (Id pliId : newPliToSubTypeMap.keySet()) esPliIds.add(String.valueOf(pliId));

                            System.debug('[FT Closure] Step 2: Matched ' + esPliIds.size() + ' PLIs on New SB. Generating invoices...');
                            Boolean oldFlag2 = CreateInvoiceController.byPassQuery;
                            Map<Id, Id> esInvoiceMap;
                            try {
                                CreateInvoiceController.byPassQuery = true;
                                esInvoiceMap = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(esPliIds, true, newPliToSubTypeMap, null);
                            } finally {
                                CreateInvoiceController.byPassQuery = oldFlag2;
                            }

                            if (esInvoiceMap != null && !esInvoiceMap.isEmpty()) {
                                List<Invoice__c> esInvoices = [
                                    SELECT Id, Name FROM Invoice__c WHERE Id IN :esInvoiceMap.values()
                                ];

                                // Added By Akshay - Receipts and CMs are on the NEW CU after fund transfer (not Old CU)
                                List<Receipt__c> esReceipts = [
                                    SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Receipt_Date__c, Applied_Amount_Number__c
                                    FROM Receipt__c
                                    WHERE Customer_Unit__c = :newCustomerUnitId
                                      AND (Receipt_Status__c = 'Available' OR Receipt_Status__c = 'Partially Applied' OR Receipt_Status__c = 'Open')
                                      AND Unapplied_Amount__c > 0
                                ];
                                List<Credit_Memo__c> esCreditMemos = [
                                    SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Credit_Memo_Date__c, Applied_Amount_Number__c
                                    FROM Credit_Memo__c
                                    WHERE Customer_Unit__c = :newCustomerUnitId
                                      AND Cancelled__c = false
                                      AND Unapplied_Amount__c > 0
                                ];
                                if (!esInvoices.isEmpty() && (!esReceipts.isEmpty() || !esCreditMemos.isEmpty())) {
                                    System.debug('[FT Closure] Step 2: ES invoices generated. Payments will be applied in Step 3.5.');
                                }
                            }
                            System.debug('[FT Closure] Step 2: ES processing complete.');
                        } else {
                            System.debug('[FT Closure] Step 2: No matching PLIs found on New SB for Early Settlement.');
                        }
                    }
                } else {
                    System.debug('[FT Closure] Step 2: No Early Settlement invoices found on Old CU. Skipping.');
                }


                // STEP 3: Replicate Accelerated Payment invoices from Old SB onto New SB
                // Requirement: "Create all Accelerated invoices as per Old Booking — based on the flag and SubType field"
                // Source of truth = Invoices on Old CU that already have SubType__c = 'Accelerated Payment'
                // We match those Old SB PLIs to New SB PLIs by Date + Amount, then generate invoices on New SB.
                System.debug('[FT Closure] STEP 3: Starting Tail-end Acceleration based on Old CU Accelerated Payment invoices...');

                List<Invoice__c> oldAcceleratedInvoices = [
                    SELECT Id, Name, Payment_Term__c,
                           Payment_Term__r.Payment_Date__c,
                           Payment_Term__r.Due_Amount_Number__c,
                           Payment_Term__r.Installment__c
                    FROM Invoice__c
                    WHERE Customer_Unit__c = :existingCustomerUnitId
                      AND SubType__c = 'Accelerated Payment'
                      AND Reversal_Invoice__c = false
                      AND Payment_Term__c != null
                ];

                if (!oldAcceleratedInvoices.isEmpty()) {
                    System.debug('[FT Closure] Step 3: Found ' + oldAcceleratedInvoices.size() + ' Accelerated Payment invoices on Old CU. Matching to New SB...');

                    // Build PLI-like list from Old SB invoices for date+amount matching
                    List<Payment_Line_Item__c> oldAcceleratedPlis = new List<Payment_Line_Item__c>();
                    for (Invoice__c inv : oldAcceleratedInvoices) {
                        if (inv.Payment_Term__r != null) {
                            oldAcceleratedPlis.add(new Payment_Line_Item__c(
                                Id = inv.Payment_Term__c,
                                Payment_Date__c = inv.Payment_Term__r.Payment_Date__c,
                                Due_Amount_Number__c = inv.Payment_Term__r.Due_Amount_Number__c,
                                Installment__c = inv.Payment_Term__r.Installment__c
                            ));
                        }
                    }

                    if (!oldAcceleratedPlis.isEmpty()) {
                        // Match Old SB Accelerated PLIs to New SB PLIs by Date + Amount
                        Map<Id, String> tailendNewPliMap = matchOldPlisToNew(oldAcceleratedPlis, newCustomerUnitId, 'Accelerated Payment');

                        if (!tailendNewPliMap.isEmpty()) {
                            List<String> tailendPliIds = new List<String>();
                            for (Id pliId : tailendNewPliMap.keySet()) tailendPliIds.add(String.valueOf(pliId));

                            System.debug('[FT Closure] Step 3: Matched ' + tailendPliIds.size() + ' PLIs on New SB. Generating invoices...');
                            Boolean oldFlag3 = CreateInvoiceController.byPassQuery;
                            Map<Id, Id> tailendInvoiceMap;
                            try {
                                CreateInvoiceController.byPassQuery = true;
                                tailendInvoiceMap = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(tailendPliIds, true, tailendNewPliMap, null);
                            } finally {
                                CreateInvoiceController.byPassQuery = oldFlag3;
                            }

                            if (tailendInvoiceMap != null && !tailendInvoiceMap.isEmpty()) {
                                List<Invoice__c> tailendInvoices = [
                                    SELECT Id, Name FROM Invoice__c WHERE Id IN :tailendInvoiceMap.values()
                                ];

                                // Added By Akshay - Mark Is_Accelerated_Payment__c = true on all generated Accelerated invoices
                                // ProfromaInvoiveCreationFromInstallment() only sets this flag via invoiceCreationFromPlan()
                                // with an Assignment Case. We must set it explicitly here for FT Resale context.
                                List<Invoice__c> invToMarkAccelerated = new List<Invoice__c>();
                                for (Invoice__c inv : tailendInvoices) {
                                    invToMarkAccelerated.add(new Invoice__c(Id = inv.Id, Is_Accelerated_Payment__c = true));
                                }
                                if (!invToMarkAccelerated.isEmpty()) {
                                    update invToMarkAccelerated;
                                }

                                // Accelerated payment invoice generation complete. Payments will be applied in Step 3.5.
                            }

                            System.debug('[FT Closure] Step 3: Accelerated Payment processing complete.');
                        } else {
                            System.debug('[FT Closure] Step 3: No matching PLIs found on New SB for Accelerated Payment.');
                        }
                    }
                } else {
                    System.debug('[FT Closure] Step 3: No Accelerated Payment invoices found on Old CU. Skipping.');
                }

                // Added By Akshay - STEP 3.5: Apply remaining transferred funds to ALL Open invoices on New CU (Admin, Oqood, Accelerated)
                System.debug('[FT Closure] Step 3.5: Applying remaining transferred funds to all Open invoices on New CU.');
                List<Invoice__c> openInvoicesToPay = [
                    SELECT Id, Name, Customer_Unit__c, BalanceToPay__c, VAT_Amount__c, Payment_Term__c, 
                    Invoice_Due_Date__c, GL_Date__c, Amount_Paid__c, Due_Amount_Inclusive_VAT__c,
                    Payment_Term__r.Installment__c, Additional_Charge_Line_Item__c,
                    Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c,
                    Invoice_Description__c, Transaction_Type__r.Oracle_Transaction_Type_Name__c, 
                    Adjusted_Amount__c, Invoice_Status__c, Invoice_Category__c, Is_Migrated__c,
                    Transaction_Type__c
                    FROM Invoice__c 
                    WHERE Customer_Unit__c = :newCustomerUnitId 
                      AND Invoice_Status__c IN ('Open', 'Partially Paid')
                      AND Reversal_Invoice__c = false
                ];

                List<Receipt__c> availableReceipts = [
                    SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Receipt_Date__c, Applied_Amount_Number__c
                    FROM Receipt__c
                    WHERE Customer_Unit__c = :newCustomerUnitId
                      AND (Receipt_Status__c = 'Available' OR Receipt_Status__c = 'Partially Applied' OR Receipt_Status__c = 'Open')
                      AND Unapplied_Amount__c > 0
                ];
                List<Credit_Memo__c> availableCreditMemos = [
                    SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Credit_Memo_Date__c, Applied_Amount_Number__c
                    FROM Credit_Memo__c
                    WHERE Customer_Unit__c = :newCustomerUnitId
                      AND Cancelled__c = false
                      AND Unapplied_Amount__c > 0
                ];

                if (!openInvoicesToPay.isEmpty() && (!availableReceipts.isEmpty() || !availableCreditMemos.isEmpty())) {
                    System.debug('[FT Closure] Step 3.5: Found ' + openInvoicesToPay.size() + ' open invoices and available funds. Applying payments.');
                    InvoiceTailendApplication.applyPayments(openInvoicesToPay, availableReceipts, availableCreditMemos);
                } else {
                    System.debug('[FT Closure] Step 3.5: No open invoices or no available funds to apply.');
                }


                // Added By Akshay - STEP 4: Advance Invoicing Logic to sweep remaining unapplied funds after FT Case Closure
                // After ES and Accelerated payments are applied, check if there are still unapplied funds on the NEW CU.
                // All funds are on newCustomerUnitId after the fund transfer — NOT existingCustomerUnitId (Old CU).
                System.debug('[FT Closure] Step 4: Scheduling AdvanceInvoicingBatch on New CU...');
                // Added By Akshay - 01-Jun-2026  
                // Note: We deliberately do NOT check for remaining unapplied funds here because 
                // Credit Memos may still be generating asynchronously. The AdvanceInvoicingBatch 
                // will query the funds itself 1 minute later.
                if (System.isFuture() || System.isBatch()) {
                    String jobName = 'AdvanceInvoicing_FT_' + newCustomerUnitId + '_' + String.valueOf(System.now().getTime());
                    System.scheduleBatch(new AdvanceInvoicingBatch(new List<Id>{newCustomerUnitId}, ftCase, 0, true), jobName, 1, 50);
                } else {
                    Database.executeBatch(new AdvanceInvoicingBatch(new List<Id>{newCustomerUnitId}, ftCase, 0, true), 50);
                }

            } catch (Exception e) {
                System.debug('[FT Closure] Error processing Case ' + ftCase.Id + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
            }
        }
        
        // Added By Akshay - Enqueue integration jobs ONCE for all accumulated transactions to avoid Queueable limit
        // Guard: Only enqueue if we still have Queueable slots available.
        // When called from @future context (e.g. our test scripts), invoice creation Flows/Triggers
        // may have already consumed the 1 allowed Queueable slot, causing "Too many queueable jobs" error.
        if (!TransactionTriggerHelper.pendingIntegrationRecords.isEmpty()) {
            if (Limits.getLimitQueueableJobs() > Limits.getQueueableJobs()) {
                System.enqueueJob(new IntegrationHandlerBulkRecursive(TransactionTriggerHelper.pendingIntegrationRecords));
            } else {
                System.debug('[FT Closure] WARNING: No Queueable slots remaining — skipping IntegrationHandlerBulkRecursive enqueue. Records: ' + TransactionTriggerHelper.pendingIntegrationRecords.size());
            }
        }

        System.debug('[FT Closure] Method Completed.');
    }

    // Added By Akshay - Helper method to match Old Booking PLIs to New Booking PLIs based on Date, Amount, and Installment
    public static Map<Id, String> matchOldPlisToNew(List<Payment_Line_Item__c> oldPlis, Id newCustomerUnitId, String subType) {
        Map<Id, String> result = new Map<Id, String>();
        if (oldPlis == null || oldPlis.isEmpty()) return result;
        
        List<Payment_Line_Item__c> newPlis = [
            SELECT Id, Due_Amount_Number__c, Payment_Date__c, Installment__c
            FROM Payment_Line_Item__c
            WHERE Selected_Payment_Plan__r.Customer_Unit__c = :newCustomerUnitId
              AND Selected_Payment_Plan__r.Is_Active__c = true
              AND Invoice_Generated__c = false
        ];
        
        for (Payment_Line_Item__c oldPli : oldPlis) {
            for (Payment_Line_Item__c newPli : newPlis) {
                // Added By Akshay - Match on Date + Amount only. Installment__c numbering differs between Old SB and New SB payment plans
                if (oldPli.Payment_Date__c == newPli.Payment_Date__c && 
                    oldPli.Due_Amount_Number__c == newPli.Due_Amount_Number__c &&
                    !result.containsKey(newPli.Id)) {
                    result.put(newPli.Id, subType);
                    break;
                }
            }
        }
        return result;
    }
    
    public static void createCMAndDMForFGRFundTransfer(List<Case> newList, Map<Id, Case> oldMap) {
        Map<Id, Case> eligibleCases = new Map<Id, Case>();
    
        for (Case cs : newList) {
            Case oldCase = oldMap.get(cs.Id);
            if (cs.Status == 'Closed' && oldCase.Status != 'Closed' && cs.RecordTypeId != null && String.isNotBlank(cs.JSON_Data__c)) {
                Schema.RecordTypeInfo rtInfo = Case.SObjectType.getDescribe().getRecordTypeInfosById().get(cs.RecordTypeId);
    
                if (rtInfo != null && rtInfo.getName() == 'FGR Fund Transfer') {
                    eligibleCases.put(cs.Id, cs);
                }
            }
        }
    
        if (eligibleCases.isEmpty()) {
            return;
        }
    
        Set<Id> apInvoiceIds = new Set<Id>();
    
        for (Case cs : eligibleCases.values()) {
    
            List<Object> jsonList = (List<Object>) JSON.deserializeUntyped(cs.JSON_Data__c);
    
            for (Object obj : jsonList) {
    
                Map<String, Object> rowData = (Map<String, Object>) obj;
    
                if (rowData.containsKey('Id') && rowData.get('Id') != null) {
                    apInvoiceIds.add((Id) rowData.get('Id'));
                }
            }
        }
    
        if (apInvoiceIds.isEmpty()) {
            return;
        }
    
        Map<Id, AP_Invoice__c> apInvoiceMap = new Map<Id, AP_Invoice__c>([SELECT Id, Due_Amount__c, Amount_Paid__c, Funds_On_Hold__c FROM AP_Invoice__c WHERE Id IN :apInvoiceIds]);    
        List<Credit_Memo__c> creditMemoList = new List<Credit_Memo__c>();
        List<AP_Credit_Memo__c> apCreditMemoList = new List<AP_Credit_Memo__c>();
        Map<Id, Decimal> apInvoiceAmountPaidIncrements = new Map<Id, Decimal>();
        Map<Id, Decimal> apInvoiceFundsOnHold = new Map<Id, Decimal>();
        
        for (Case cs : eligibleCases.values()) {
    
            List<Object> jsonList = (List<Object>) JSON.deserializeUntyped(cs.JSON_Data__c);
            for (Object obj : jsonList) {
                Map<String, Object> rowData = (Map<String, Object>) obj;
                if (rowData.get('Id') == null) {
                    continue;
                }
    
                Id apInvoiceId = (Id) rowData.get('Id');
    
                if (!apInvoiceMap.containsKey(apInvoiceId)) {
                    continue;
                }
    
                AP_Invoice__c apInv = apInvoiceMap.get(apInvoiceId);
                Decimal transferAmount = (Decimal) rowData.get('amountToTransfer');
                
                Credit_Memo__c cm = new Credit_Memo__c();
                cm.Customer_Unit__c = cs.New_Customer_Unit__c;
                cm.Sales_Booking__c = cs.New_Sales_Booking__c;
                cm.RecordTypeId = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Applicable').getRecordTypeId();
                cm.Credit_Amount_Number__c = transferAmount;
                cm.Credit_Memo_Date__c = Date.today();
                cm.GL_Date__c = Date.today();
                cm.Case__c = cs.Id;
                cm.Credit_Memo_Type__c = 'FGR Fund Transfer';
                cm.AP_Invoice__c = apInv.Id;
                creditMemoList.add(cm);
    
                AP_Credit_Memo__c apCM = new AP_Credit_Memo__c();
                apCM.AP_Credit_Amount__c = transferAmount * -1;
                apCM.AP_Credit_Memo_Category__c = 'Actual';
                apCM.AP_Credit_Memo_Date__c = Date.today();
                apCM.GL_Date__c = Date.today();
                apCM.Case__c = cs.Id;
                apCM.Currency__c = 'AED';
                apCM.Customer_Unit__c = cs.Existing_Customer_Unit__c;
                apCM.Sales_Booking__c = cs.Sales_Booking__c;
                apCM.AP_Credit_Memo_Type__c = 'FGR Fund Transfer';
                apCM.AP_Invoice__c = apInv.Id;
                apCM.Sync_AP_Credit_Memo_to_Oracle__c = true;
                apCM.Billing_Date__c = Date.today();
                apCM.GL_Date__c = Date.today();
                apCreditMemoList.add(apCM);
                
                apInvoiceAmountPaidIncrements.put(apInvoiceId, (apInvoiceAmountPaidIncrements.containsKey(apInvoiceId) ? apInvoiceAmountPaidIncrements.get(apInvoiceId) : 0) + transferAmount);
                apInvoiceFundsOnHold.put(apInvoiceId, (apInvoiceFundsOnHold.containsKey(apInvoiceId) ? apInvoiceFundsOnHold.get(apInvoiceId) : 0) + transferAmount);
            }
        }

        if (!creditMemoList.isEmpty()) {
            insert creditMemoList;
        }
    
        if (!apCreditMemoList.isEmpty()) {
            insert apCreditMemoList;
        }
        
        if (!apInvoiceAmountPaidIncrements.isEmpty()) {
            List<AP_Invoice__c> apInvoicesToUpdate = new List<AP_Invoice__c>();
        
            for (Id apInvoiceId : apInvoiceAmountPaidIncrements.keySet()) {
                AP_Invoice__c existingInvoice = apInvoiceMap.get(apInvoiceId);
        
                apInvoicesToUpdate.add(new AP_Invoice__c(Id = apInvoiceId, 
                                                            Funds_On_Hold__c = (existingInvoice.Funds_On_Hold__c == null ? 0 : existingInvoice.Funds_On_Hold__c) 
                                                                                - apInvoiceFundsOnHold.get(apInvoiceId),
                                                            Amount_Paid__c = (existingInvoice.Amount_Paid__c == null ? 0 : existingInvoice.Amount_Paid__c)
                                                                                + apInvoiceAmountPaidIncrements.get(apInvoiceId)
                ));
            }
        
            update apInvoicesToUpdate;
        }
    }
    
    public static void updateTargetCustomerUnitOnCase(List<Case> recordNewList, Map<Id, Case> oldMap) {
        Set<Id> salesBookingIds = new Set<Id>();
        List<Case> eligibleCaseRecordList = new List<Case>();
            
        for (Case cs : recordNewList) {
            if (oldMap != null && cs.New_Sales_Booking__c != null && cs.New_Sales_Booking__c != oldMap.get(cs.Id).New_Sales_Booking__c 
                    && cs.RecordTypeId == Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('FGR_Fund_Transfer').getRecordTypeId()) {
                salesBookingIds.add(cs.New_Sales_Booking__c);
                eligibleCaseRecordList.add(cs);
            }
        }
    
        if (salesBookingIds.isEmpty()) {
            return;
        }
    
        Map<Id, Id> salesBookingToCustomerUnit = new Map<Id, Id>();
        for (Customer_Unit__c cu : [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Sales_Booking__c IN :salesBookingIds AND Unit_Active__c = 'Yes' ORDER BY CreatedDate ASC]) {
            if (!salesBookingToCustomerUnit.containsKey(cu.Sales_Booking__c)) {
                salesBookingToCustomerUnit.put(cu.Sales_Booking__c, cu.Id);
            }
        }
    
        for (Case cs : eligibleCaseRecordList) {
            cs.New_Customer_Unit__c = salesBookingToCustomerUnit.get(cs.New_Sales_Booking__c);
        }
    }
    
    public static void handleOwnerChangeToUser(List<Case> recordNewList, Map<Id, Case> recordOldMap) { //start of version-2 
    if (recordOldMap == null || recordOldMap.isEmpty()) return;

        Set<String> emailQueueDevNames = new Set<String>();
        for (Queue_Assignment_Config__mdt cfg : [
            SELECT Queue_Developer_Name__c
            FROM Queue_Assignment_Config__mdt
            WHERE Is_Active__c = true
            AND Queue_Developer_Name__c != null
        ]) {
            emailQueueDevNames.add(cfg.Queue_Developer_Name__c);
        }

        Set<Id> emailQueueIds = new Set<Id>();
        for (Group g : [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue'
            AND DeveloperName IN :emailQueueDevNames
        ]) {
            emailQueueIds.add(g.Id);
        }

        for (Case newCase : recordNewList) {
            Case oldCase = recordOldMap.get(newCase.Id);
            if (oldCase == null) continue;

            if (newCase.Origin != 'Email') continue;

            Boolean movedFromQueueToUser =
                oldCase.OwnerId != null &&
                emailQueueIds.contains(oldCase.OwnerId) &&
                newCase.OwnerId != null &&
                !emailQueueIds.contains(newCase.OwnerId);

            if (
                movedFromQueueToUser &&
                (String.isBlank(newCase.Status) || newCase.Status == 'Open')
            ) {
                newCase.Status = 'In Progress';
            }
        }
    }//end of version-2
    public static void handleRecordTypeChangeOnQueueMove(List<Case> recordNewList, Map<Id, Case> recordOldMap) {//start of version 3
    if (recordOldMap == null || recordOldMap.isEmpty()) return;  

    List<Case> candidateCases = new List<Case>();
    Set<Id> candidateOwnerIds = new Set<Id>();

    for (Case newCase : recordNewList) {
        Case oldCase = recordOldMap.get(newCase.Id);
        if (oldCase == null) continue;                                   
        if (newCase.Origin != 'Email') continue;
        if (newCase.OwnerId == oldCase.OwnerId) continue;                
        if (newCase.OwnerId == null) continue;
        if (newCase.OwnerId.getSObjectType() != Group.SObjectType) continue;
        
        candidateCases.add(newCase);
        candidateOwnerIds.add(newCase.OwnerId);
    }

    if (candidateCases.isEmpty()) return;
    Map<String, Queue_Assignment_Config__mdt> enabledCfgByQueueDev = 
        new Map<String, Queue_Assignment_Config__mdt>();
    
    for (Queue_Assignment_Config__mdt cfg : [
        SELECT Queue_Developer_Name__c, 
               Case_RecordType_Developer_Name__c,
               Enable_RecordType_Change_On_Queue_Move__c
        FROM Queue_Assignment_Config__mdt
        WHERE Enable_RecordType_Change_On_Queue_Move__c = true
        AND Queue_Developer_Name__c != null
        AND Case_RecordType_Developer_Name__c != null
    ]) {
        enabledCfgByQueueDev.put(cfg.Queue_Developer_Name__c, cfg);
    }

    if (enabledCfgByQueueDev.isEmpty()) return;

    // Fetch queues matching candidate owners AND matching enabled CMDT configs
    Map<Id, String> queueIdToDevName = new Map<Id, String>();
    for (Group g : [
        SELECT Id, DeveloperName
        FROM Group
        WHERE Id IN :candidateOwnerIds
        AND Type = 'Queue'
        AND DeveloperName IN :enabledCfgByQueueDev.keySet()
    ]) {
        queueIdToDevName.put(g.Id, g.DeveloperName);
    }
    
    if (queueIdToDevName.isEmpty()) return;

    Map<String, Schema.RecordTypeInfo> allCaseRTInfos = 
        Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName();
    
    Map<String, Id> queueDevNameToRTId = new Map<String, Id>();
    
    for (Queue_Assignment_Config__mdt cfg : enabledCfgByQueueDev.values()) {
        String rtDevName = cfg.Case_RecordType_Developer_Name__c;
        if (allCaseRTInfos.containsKey(rtDevName) && 
            allCaseRTInfos.get(rtDevName).isActive()) {
            queueDevNameToRTId.put(
                cfg.Queue_Developer_Name__c, 
                allCaseRTInfos.get(rtDevName).getRecordTypeId()
            );
        }
    }
    
    if (queueDevNameToRTId.isEmpty()) return;

    // Apply RecordType changes
        Set<Id> managedRecordTypeIds = new Set<Id>(queueDevNameToRTId.values());  // build once

        for (Case newCase : candidateCases) {
            String ownerQueueDevName = queueIdToDevName.get(newCase.OwnerId);
            if (ownerQueueDevName == null) continue;

            Id expectedRtId = queueDevNameToRTId.get(ownerQueueDevName);
            if (expectedRtId == null) continue;

            if (newCase.RecordTypeId != expectedRtId &&
                managedRecordTypeIds.contains(newCase.RecordTypeId)) {  // O(1) lookup
                newCase.RecordTypeId = expectedRtId;
            }
        }
    
      } //end of version-3
      // v2 Pruthvi — Bitrix-30426
public static void stampOriginalRecordType(List<Case> newList) {
    Set<Id> rtIds = new Set<Id>();
    for (Case cs : newList) {
        if (cs.Origin == 'Email' && cs.RecordTypeId != null) {
            rtIds.add(cs.RecordTypeId);
        }
    }
    if (rtIds.isEmpty()) return;

    Map<Id, String> rtIdToDevName = new Map<Id, String>();
    for (RecordType rt : [
        SELECT Id, DeveloperName
        FROM RecordType
        WHERE Id IN :rtIds
    ]) {
        rtIdToDevName.put(rt.Id, rt.DeveloperName);
    }

    List<Case> toStamp = new List<Case>();
    for (Case cs : newList) {
        if (cs.Origin == 'Email' &&
            cs.RecordTypeId != null &&
            rtIdToDevName.containsKey(cs.RecordTypeId)) {
            toStamp.add(new Case(
                Id = cs.Id,
                Original_Record_Type_Developer_Name__c = rtIdToDevName.get(cs.RecordTypeId)
            ));
        }
    }
    if (!toStamp.isEmpty()) update toStamp;
}
    
 // Added By Akshay - START
    public static void updateAMLCaseStatusOnReceipt(List<Case> recordNewList, Map<Id, Case> recordOldMap) {
        Set<Id> receiptIdsCompleted = new Set<Id>();
        Set<Id> receiptIdsRejected = new Set<Id>();
        Id rtId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Receipt Allocation')?.getRecordTypeId();
        Map<Id,Id> mapOfRecIdToCaseId = new Map<Id,Id>();
        Map<Id,Case> mapOfRecIdToCase = new Map<Id,Case>();

        if (rtId == null) return;
        
        for (Case c : recordNewList) {
            Case oldC = recordOldMap.get(c.Id);
            if (c.RecordTypeId == rtId && c.Status == 'Closed' && oldC.Status != 'Closed' && c.Receipt__c != null) {
                receiptIdsCompleted.add(c.Receipt__c);
            }
            if (c.RecordTypeId == rtId && c.Status == 'Rejected' && oldC.Status != 'Rejected' && c.Receipt__c != null) {
                receiptIdsRejected.add(c.Receipt__c);
            }
            mapOfRecIdToCaseId.put(c.Receipt__c,c.Id);
            mapOfRecIdToCase.put(c.Receipt__c,c);
        }
        
        if (receiptIdsCompleted.isEmpty() && receiptIdsRejected.isEmpty()) return;
        
        Map<Id, Receipt__c> receiptsMap = new Map<Id, Receipt__c>();
        //if (!receiptIdsCompleted.isEmpty()) {
            receiptsMap = new Map<Id, Receipt__c>([SELECT Id, Customer_Unit__c, Suggested_SB__c,
                                                          Is_Receipt_Reversed__c,
                                                          Sync_Receipt_to_Oracle__c,OIC_Paas_Id__c
                                                   FROM Receipt__c 
                                                   WHERE (Id IN :receiptIdsCompleted OR Id IN :receiptIdsRejected)]);
        //}
        
        // Find CUs for the Sales Bookings if Suggested_SB__c is populated
        Map<String, Customer_Unit__c> sbNumToCuMap = new Map<String, Customer_Unit__c>();
        Set<String> suggestedSBs = new Set<String>();
        for (Receipt__c r : receiptsMap.values()) {
            if (String.isNotBlank(r.Suggested_SB__c)) {
                suggestedSBs.add(r.Suggested_SB__c);
            }
        }
        if (!suggestedSBs.isEmpty()) {
            for (Customer_Unit__c cu : [SELECT Id, Sales_Booking__c, Sales_Booking__r.SB_Number__c 
                                        FROM Customer_Unit__c 
                                        WHERE Sales_Booking__r.SB_Number__c IN :suggestedSBs AND Unit_Active__c = 'Yes']) {
                if (!sbNumToCuMap.containsKey(cu.Sales_Booking__r.SB_Number__c)) {
                    sbNumToCuMap.put(cu.Sales_Booking__r.SB_Number__c, cu);
                }
            }
        }
        
        List<Receipt__c> receiptsToUpdate = new List<Receipt__c>();
        Set<Id> customerUnitIdsForThresholdRecheck = new Set<Id>();
        for (Id rId : receiptIdsCompleted) {
            Receipt__c r = new Receipt__c(Id = rId);
            r.put('AML_Case_Status__c', 'Completed');
            
            Receipt__c queriedR = receiptsMap.get(rId);
            if(queriedR.Third_Party__c == 'No') {
                  r.Customer_Unit__c = mapOfRecIdToCase.get(rId).Existing_Customer_Unit__c;
                  r.Sales_Booking__c = mapOfRecIdToCase.get(rId).Sales_Booking__c;
                  r.Unidentified__c = false;
                  r.Is_Converted_To_Identified__c = true;
                  r.Is_Receipt_Not_Realized__c = false;
                  
            }
            else {
                if (queriedR != null && queriedR.Customer_Unit__c != null) {
                    r.Unidentified__c = false;
                    r.Is_Converted_To_Identified__c = true;
                    r.Sync_Receipt_to_Oracle__c = true;
                    r.Is_Receipt_Not_Realized__c = false;
                    customerUnitIdsForThresholdRecheck.add(queriedR.Customer_Unit__c);
                }
                /*if (queriedR != null && String.isNotBlank(queriedR.Suggested_SB__c)) {
                    // If Suggested_SB__c is present, identify the Receipt with the SB and CU
                    Customer_Unit__c cu = sbNumToCuMap.get(queriedR.Suggested_SB__c);
                    if (cu != null) {
                        r.Customer_Unit__c = cu.Id;
                        r.Sales_Booking__c = cu.Sales_Booking__c;
                        customerUnitIdsForThresholdRecheck.add(cu.Id);
                    }
                    r.Unidentified__c = false;
                    r.Is_Converted_To_Identified__c = true;
                    r.Sync_Receipt_to_Oracle__c = true;
                    r.Is_Receipt_Not_Realized__c = false;
                }*/
            }
            
            
            receiptsToUpdate.add(r);
        }
        /*List<Id> caseIdList = new List<Id>();
        for (Id rId : receiptIdsRejected) {
            Receipt__c queriedR = receiptsMap.get(rId);
            if(queriedR.Sync_Receipt_to_Oracle__c == true && queriedR.OIC_Paas_Id__c != null) {
                caseIdList.add(mapOfRecIdToCaseId.get(queriedR.Id));
            }
        }
        if(!caseIdList.isEmpty()) {
            ReopenPopCaseController.reopenCases(caseIdList);
        }*/
        for (Id rId : receiptIdsRejected) {
            Receipt__c rec = new Receipt__c(Id = rId);
            rec.put('AML_Case_Status__c', 'Rejected');
            /*Receipt__c queriedR = receiptsMap.get(rId);
            if(queriedR.Sync_Receipt_to_Oracle__c == true && queriedR.OIC_Paas_Id__c != null) {
                receiptsToUpdate.add(rec);
                continue;
            }
            if(!queriedR.Is_Receipt_Reversed__c) {
                rec.Customer_Unit__c = null;
                rec.Sales_Booking__c = null;
                rec.Unidentified__c = true;
                rec.Is_Converted_To_Identified__c = false;
            }*/
            receiptsToUpdate.add(rec);
        }
        
        if (!receiptsToUpdate.isEmpty()) {
            update receiptsToUpdate;
        }
        if(!customerUnitIdsForThresholdRecheck.isEmpty()) {
            ReceiptValidationHelper.processAutoQueueOnCaseClosure(customerUnitIdsForThresholdRecheck);
        }
    }
    // Added By Akshay - END
    
    @InvocableMethod(label='Evaluate AML Case Documents' description='Checks if the required AML documents are attached to a Case via DocLink__c')
    public static void evaluateAMLCaseDocuments(List<Id> caseIds) {
        if (caseIds == null || caseIds.isEmpty()) return;
        
        // Filter for Receipt Allocation cases
        List<Case> casesToEvaluate = [
            SELECT Id, Status, Documents_Attached__c, EDD_Document_Attached__c 
            FROM Case 
            WHERE Id IN :caseIds AND RecordType.Name = 'Receipt Allocation'
        ];
        
        if (casesToEvaluate.isEmpty()) return;
        
        Set<String> filteredCaseIdStrings = new Set<String>();
        Map<Id, Case> casesMap = new Map<Id, Case>();
        for (Case c : casesToEvaluate) {
            filteredCaseIdStrings.add(String.valueOf(c.Id));
            casesMap.put(c.Id, c);
        }
        
        // Query open tasks for these cases to check for specific subjects
        Set<Id> validCaseIds = casesMap.keySet();
        List<Task> openTasks = [
            SELECT WhatId, Subject 
            FROM Task 
            WHERE WhatId IN :validCaseIds 
            AND Status != 'Completed' 
            AND (Subject = '3rd Party Documents Arrangement' OR Subject = 'EDD Documents Arrangement')
        ];
        
        Map<Id, Set<String>> caseIdToTaskSubjects = new Map<Id, Set<String>>();
        for (Task t : openTasks) {
            if (!caseIdToTaskSubjects.containsKey(t.WhatId)) {
                caseIdToTaskSubjects.put(t.WhatId, new Set<String>());
            }
            caseIdToTaskSubjects.get(t.WhatId).add(t.Subject);
        }
        
        // Query DocLink__c records linked to these cases via Parent_Record__c
        // and get Document_Type__c from the related Document_Repo__c
        List<DocLink__c> docLinks = [SELECT Parent_Record__c, Document__r.Document_Type__c 
                                     FROM DocLink__c 
                                     WHERE Parent_Record__c IN :filteredCaseIdStrings 
                                     AND Document__r.Document_Type__c != null];
        if (docLinks.isEmpty()) return;
        
        // Build a map of Case Id -> Set of Document Types from Document_Repo__c
        Map<String, Set<String>> caseIdToDocTypesMap = new Map<String, Set<String>>();
        for (DocLink__c dl : docLinks) {
            if (!caseIdToDocTypesMap.containsKey(dl.Parent_Record__c)) {
                caseIdToDocTypesMap.put(dl.Parent_Record__c, new Set<String>());
            }
            caseIdToDocTypesMap.get(dl.Parent_Record__c).add(dl.Document__r.Document_Type__c);
        }
        
        List<Case> casesToUpdate = new List<Case>();
        for (String caseIdStr : caseIdToDocTypesMap.keySet()) {
            Set<String> presentTypes = caseIdToDocTypesMap.get(caseIdStr);
            Case c = casesMap.get(Id.valueOf(caseIdStr));
            if (c == null) continue;
            
            Set<String> taskSubjects = caseIdToTaskSubjects.get(c.Id);
            if (taskSubjects == null) taskSubjects = new Set<String>();
            
            Boolean needsUpdate = false;
            Case updateCase = new Case(Id = c.Id);
            
            // Check KYC Documents
            if (taskSubjects.contains('3rd Party Documents Arrangement')) {
                if (c.Documents_Attached__c == false &&
                    presentTypes.contains('Third-Party Declaration Letter') && 
                    presentTypes.contains('Passport Copy of the third-party payer')) {
                    
                    updateCase.Documents_Attached__c = true;
                    needsUpdate = true;
                }
            }
            
            // Check EDD Document
            if (taskSubjects.contains('EDD Documents Arrangement')) {
                if (c.EDD_Document_Attached__c == false &&
                    presentTypes.contains('Enhanced Due Diligence (EDD)')) {
                    
                    updateCase.EDD_Document_Attached__c = true;
                    needsUpdate = true;
                }
            }
            
            if (needsUpdate) {
                casesToUpdate.add(updateCase);
            }
        }
        
        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate;
        }
    }

    public static final String MORTGAGE_PENDING_STATUS = 'Pending Mortgage Team Review';//vamsi - mortgage 
    private static final String MORTGAGE_DUMMY_ACCOUNT_NAME = 'Valued Client';

    // Associates a new Mortgage Case with the matching account, sales booking,
    // customer unit and property (inventory) from whatever the customer supplied:
    // SB number first, then registered email, then unit number (+ project name).
    // Only blank fields are filled — and this runs on after insert only, so the
    // mortgage team can re-assign the account later; nothing re-stamps it.
    // When no registered customer matches at all, the shared dummy account
    // ('Valued Client') is tagged so the case is never left account-less.
    public static void resolveMortgageCaseAssociations(Map<Id, Case> caseMap) {
        Id mortgageRTId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Mortgage')
            ?.getRecordTypeId();
        if (mortgageRTId == null) return;

        // Match keys come from the trigger snapshot
        Map<Id, Case> mortgageCases = new Map<Id, Case>();
        Set<String> sbNumbers = new Set<String>();
        Set<String> emails = new Set<String>();
        Set<String> unitNumbers = new Set<String>();
        for (Case c : caseMap.values()) {
            if (c.RecordTypeId != mortgageRTId) continue;
            mortgageCases.put(c.Id, c);
            if (String.isNotBlank(c.Sales_Booking_Number__c)) {
                sbNumbers.add(c.Sales_Booking_Number__c.trim());
            }
            String email = String.isNotBlank(c.Email__c) ? c.Email__c : c.SuppliedEmail;
            if (String.isNotBlank(email)) {
                emails.add(email.trim().toLowerCase());
            }
            if (String.isNotBlank(c.Unit_Number__c)) {
                unitNumbers.add(c.Unit_Number__c.trim());
            }
        }
        if (mortgageCases.isEmpty()) return;

        // Current DB state — earlier after-insert handlers (e.g. assignCustomer)
        // may already have linked some of these fields; never overwrite them.
        Map<Id, Case> currentState = new Map<Id, Case>([
            SELECT Id, AccountId, New_Sales_Booking__c, New_Customer_Unit__c, Inventory__c
            FROM Case
            WHERE Id IN :mortgageCases.keySet()
        ]);

        // 1. Explicit Sales Booking number reference
        Map<String, Sales_Booking__c> sbNumberToBooking = new Map<String, Sales_Booking__c>();
        if (!sbNumbers.isEmpty()) {
            for (Sales_Booking__c sb : [
                SELECT Id, Name__c, Account__c,
                       (SELECT Id FROM Customer_Units__r ORDER BY CreatedDate DESC LIMIT 1)
                FROM Sales_Booking__c
                WHERE Name__c IN :sbNumbers
            ]) {
                sbNumberToBooking.put(sb.Name__c, sb);
            }
        }

        // 2. Registered customer by email
        Map<String, Account> emailToAccount = new Map<String, Account>();
        if (!emails.isEmpty()) {
            for (Account acc : [
                SELECT Id, Email_Address__c, PersonEmail
                FROM Account
                WHERE Email_Address__c IN :emails
                OR PersonEmail IN :emails
            ]) {
                if (String.isNotBlank(acc.Email_Address__c)) {
                    emailToAccount.put(acc.Email_Address__c.toLowerCase(), acc);
                } else if (String.isNotBlank(acc.PersonEmail)) {
                    emailToAccount.put(acc.PersonEmail.toLowerCase(), acc);
                }
            }
        }

        Map<Id, Sales_Booking__c> accountToLatestBooking = new Map<Id, Sales_Booking__c>();
        Map<Id, Customer_Unit__c> bookingToLatestUnit = new Map<Id, Customer_Unit__c>();
        Map<Id, Customer_Unit__c> accountToLatestUnit = new Map<Id, Customer_Unit__c>();
        Set<Id> matchedAccountIds = new Set<Id>();
        for (Account acc : emailToAccount.values()) {
            matchedAccountIds.add(acc.Id);
        }
        if (!matchedAccountIds.isEmpty()) {
            for (Sales_Booking__c sb : [
                SELECT Id, Account__c
                FROM Sales_Booking__c
                WHERE Account__c IN :matchedAccountIds
                ORDER BY CreatedDate DESC
            ]) {
                if (!accountToLatestBooking.containsKey(sb.Account__c)) {
                    accountToLatestBooking.put(sb.Account__c, sb);
                }
            }
            Set<Id> latestBookingIds = new Set<Id>();
            for (Sales_Booking__c sb : accountToLatestBooking.values()) {
                latestBookingIds.add(sb.Id);
            }
            if (!latestBookingIds.isEmpty()) {
                for (Customer_Unit__c cu : [
                    SELECT Id, Sales_Booking__c
                    FROM Customer_Unit__c
                    WHERE Sales_Booking__c IN :latestBookingIds
                    AND Unit_Active__c = 'Yes'
                    ORDER BY CreatedDate DESC
                ]) {
                    if (!bookingToLatestUnit.containsKey(cu.Sales_Booking__c)) {
                        bookingToLatestUnit.put(cu.Sales_Booking__c, cu);
                    }
                }
            }
            for (Customer_Unit__c cu : [
                SELECT Id, Account__c
                FROM Customer_Unit__c
                WHERE Account__c IN :matchedAccountIds
                AND Unit_Active__c = 'Yes'
                ORDER BY CreatedDate DESC
            ]) {
                if (!accountToLatestUnit.containsKey(cu.Account__c)) {
                    accountToLatestUnit.put(cu.Account__c, cu);
                }
            }
        }

        // 3. Property (inventory) by unit number
        List<Inventory__c> unitCandidates = new List<Inventory__c>();
        Map<Id, Customer_Unit__c> inventoryToLatestUnit = new Map<Id, Customer_Unit__c>();
        if (!unitNumbers.isEmpty()) {
            unitCandidates = [
                SELECT Id, Name, Unit_Code__c, Unit_Name__c, Project__r.Name
                FROM Inventory__c
                WHERE Unit_Code__c IN :unitNumbers
                OR Name IN :unitNumbers
                OR Unit_Name__c IN :unitNumbers
            ];
            if (!unitCandidates.isEmpty()) {
                Set<Id> candidateInventoryIds = new Map<Id, Inventory__c>(unitCandidates).keySet();
                for (Customer_Unit__c cu : [
                    SELECT Id, Inventory__c, Sales_Booking__c, Account__c
                    FROM Customer_Unit__c
                    WHERE Inventory__c IN :candidateInventoryIds
                    AND Unit_Active__c = 'Yes'
                    ORDER BY CreatedDate DESC
                ]) {
                    if (!inventoryToLatestUnit.containsKey(cu.Inventory__c)) {
                        inventoryToLatestUnit.put(cu.Inventory__c, cu);
                    }
                }
            }
        }

        Map<Id, Case> updatesById = new Map<Id, Case>();
        Set<Id> needsDummy = new Set<Id>();

        for (Case c : mortgageCases.values()) {
            Case current = currentState.get(c.Id);
            if (current == null) continue;

            Id accountId  = current.AccountId;
            Id bookingId  = current.New_Sales_Booking__c;
            Id unitId     = current.New_Customer_Unit__c;
            Id propertyId = current.Inventory__c;

            if (String.isNotBlank(c.Sales_Booking_Number__c)) {
                Sales_Booking__c sb = sbNumberToBooking.get(c.Sales_Booking_Number__c.trim());
                if (sb != null) {
                    if (bookingId == null) bookingId = sb.Id;
                    if (unitId == null && !sb.Customer_Units__r.isEmpty()) {
                        unitId = sb.Customer_Units__r[0].Id;
                    }
                    if (accountId == null) accountId = sb.Account__c;
                }
            }

            String email = String.isNotBlank(c.Email__c) ? c.Email__c : c.SuppliedEmail;
            String emailKey = String.isNotBlank(email) ? email.trim().toLowerCase() : null;
            if (emailKey != null && emailToAccount.containsKey(emailKey)) {
                Account acc = emailToAccount.get(emailKey);
                if (accountId == null) accountId = acc.Id;
                Sales_Booking__c latestSb = accountToLatestBooking.get(acc.Id);
                if (bookingId == null && latestSb != null) bookingId = latestSb.Id;
                if (unitId == null) {
                    if (latestSb != null && bookingToLatestUnit.containsKey(latestSb.Id)) {
                        unitId = bookingToLatestUnit.get(latestSb.Id).Id;
                    } else if (accountToLatestUnit.containsKey(acc.Id)) {
                        unitId = accountToLatestUnit.get(acc.Id).Id;
                    }
                }
            }

            if (String.isNotBlank(c.Unit_Number__c)) {
                Inventory__c property = matchMortgageInventory(c, unitCandidates);
                if (property != null) {
                    if (propertyId == null) propertyId = property.Id;
                    Customer_Unit__c invUnit = inventoryToLatestUnit.get(property.Id);
                    if (invUnit != null) {
                        if (unitId == null) unitId = invUnit.Id;
                        if (bookingId == null) bookingId = invUnit.Sales_Booking__c;
                        if (accountId == null) accountId = invUnit.Account__c;
                    }
                }
            }

            Case upd = new Case(Id = c.Id);
            Boolean changed = false;
            if (accountId != null && current.AccountId == null) {
                upd.AccountId = accountId;
                changed = true;
            }
            if (bookingId != null && current.New_Sales_Booking__c == null) {
                upd.New_Sales_Booking__c = bookingId;
                changed = true;
            }
            if (unitId != null && current.New_Customer_Unit__c == null) {
                upd.New_Customer_Unit__c = unitId;
                changed = true;
            }
            if (propertyId != null && current.Inventory__c == null) {
                upd.Inventory__c = propertyId;
                changed = true;
            }

            if (accountId == null) {
                needsDummy.add(c.Id);
                updatesById.put(c.Id, upd);
            } else if (changed) {
                updatesById.put(c.Id, upd);
            }
        }

        // 4. No registered match at all → tag the dummy account
        if (!needsDummy.isEmpty()) {
            List<Account> dummyAccounts = [
                SELECT Id FROM Account
                WHERE Name = :MORTGAGE_DUMMY_ACCOUNT_NAME
                LIMIT 1
            ];
            for (Id caseId : needsDummy) {
                Case upd = updatesById.get(caseId);
                upd.Is_Dummy__c = true;
                if (!dummyAccounts.isEmpty()) {
                    upd.AccountId = dummyAccounts[0].Id;
                }
            }
        }

        if (!updatesById.isEmpty()) update updatesById.values();
    }

    // Narrow, explicit-SB-number-only counterpart to resolveMortgageCaseAssociations above —
    // used where a Sales Booking number is already known and no email/unit fallback matching is wanted.
    public static void linkMortgageSalesBooking(Map<Id, Case> caseMap) {
        Id mortgageRTId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Mortgage')
            ?.getRecordTypeId();
        if (mortgageRTId == null) return;

        Set<String> sbNumbers = new Set<String>();
        for (Case c : caseMap.values()) {
            if (c.RecordTypeId != mortgageRTId) continue;
            if (String.isNotBlank(c.Sales_Booking_Number__c)) {
                sbNumbers.add(c.Sales_Booking_Number__c.trim());
            }
        }
        if (sbNumbers.isEmpty()) return;

        Map<String, Sales_Booking__c> sbNumberToBooking = new Map<String, Sales_Booking__c>();
        for (Sales_Booking__c sb : [
            SELECT Id, Name__c, Account__c,
                   (SELECT Id FROM Customer_Units__r ORDER BY CreatedDate DESC LIMIT 1)
            FROM Sales_Booking__c
            WHERE Name__c IN :sbNumbers
        ]) {
            sbNumberToBooking.put(sb.Name__c, sb);
        }
        if (sbNumberToBooking.isEmpty()) return;

        List<Case> updates = new List<Case>();
        for (Case c : caseMap.values()) {
            if (c.RecordTypeId != mortgageRTId) continue;
            if (String.isBlank(c.Sales_Booking_Number__c)) continue;
            Sales_Booking__c sb = sbNumberToBooking.get(c.Sales_Booking_Number__c.trim());
            if (sb == null) continue;

            Case upd = new Case(Id = c.Id);
            upd.New_Sales_Booking__c = sb.Id;
            upd.AccountId = sb.Account__c;
            if (!sb.Customer_Units__r.isEmpty()) {
                upd.New_Customer_Unit__c = sb.Customer_Units__r[0].Id;
            }
            updates.add(upd);
        }
        if (!updates.isEmpty()) update updates;
    }

    // A unit-number reference only counts as "sufficient matching information"
    // when it resolves to exactly one inventory (narrowed by project name if given).
    private static Inventory__c matchMortgageInventory(Case c, List<Inventory__c> candidates) {
        String unitNumber = c.Unit_Number__c.trim();
        String projectName = String.isNotBlank(c.Project_Name__c) ? c.Project_Name__c.trim() : null;

        List<Inventory__c> matches = new List<Inventory__c>();
        for (Inventory__c inv : candidates) {
            Boolean unitMatches =
                (inv.Unit_Code__c != null && unitNumber.equalsIgnoreCase(inv.Unit_Code__c)) ||
                (inv.Name != null && unitNumber.equalsIgnoreCase(inv.Name)) ||
                (inv.Unit_Name__c != null && unitNumber.equalsIgnoreCase(inv.Unit_Name__c));
            if (!unitMatches) continue;
            if (projectName != null &&
                (inv.Project__r == null || !projectName.equalsIgnoreCase(inv.Project__r.Name))) {
                continue;
            }
            matches.add(inv);
        }
        return matches.size() == 1 ? matches[0] : null;
    }

    // New Mortgage cases must start in the Mortgage Queue and in status
    // 'Pending Mortgage Team Review' regardless of creation channel (UI, API,
    // web-to-case) — the org-level assignment rule only covers web/email-to-case,
    // so both defaults are enforced here on before insert.
    public static void applyMortgageCaseDefaults(List<Case> newList) {
        Id mortgageRTId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Mortgage')
            ?.getRecordTypeId();
        if (mortgageRTId == null) return;

        List<Case> mortgageCases = new List<Case>();
        for (Case c : newList) {
            if (c.RecordTypeId == mortgageRTId) {
                mortgageCases.add(c);
            }
        }
        if (mortgageCases.isEmpty()) return;

        // Status: only override the blank/org-default value so a deliberately
        // chosen status (e.g. data migration) is respected.
        for (Case c : mortgageCases) {
            if (String.isBlank(c.Status) || c.Status == 'New') {
                c.Status = MORTGAGE_PENDING_STATUS;
            }
        }

        List<Group> mortgageQueue = [
            SELECT Id FROM Group
            WHERE Type = 'Queue' AND DeveloperName = 'Mortgage_Queue'
            LIMIT 1
        ];
        if (mortgageQueue.isEmpty()) return;

        for (Case c : mortgageCases) {
            if (c.OwnerId == null || c.OwnerId.getSObjectType() != Group.SObjectType) {
                c.OwnerId = mortgageQueue[0].Id;
            }  // end of mortgage - vamsi
        }
    }
}