/********************************************************************************
 * Class Name   : BookingCreatorService.cls
 * Created date : 
 * Created by   : 
 * Description  : 
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.1      | 24-10-2025    | Adarsh Puthalath | Creating lead from buyer details from Case
 * 1.2      | 27-10-2025    | Adarsh Puthalath | Mapping Sales manager and HOD to sales booking from case
 *************************************************************************************/
public class BookingCreatorService {

    @testvisible private static Boolean hasAlreadyRun = false; 

    public static void generateAssignmentSalesBookingAndCustomerUnit(Map<Id, Case> caseMap, Map<Id, Case> oldCaseMap) {

        if (hasAlreadyRun) return;

        Set<Id> eligibleCaseIds = new Set<Id>();
        List<Case> casesToUpdate = new List<Case>();
        List<Buyer__c> buyersToUpdate = new List<Buyer__c>();
        //Map<Id, Id> caseToSalesBookingId = new Map<Id, Id>();
      
        List<Credit_Memo__c> creditMemosToInsert = new List<Credit_Memo__c>();

        // Get the Assignment Record Type ID once and store it
        Id recordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Assignment').getRecordTypeId();
    
        // Identify eligible cases for processing
        for (Case caseRecord : caseMap.values()) {
            if (oldCaseMap.containsKey(caseRecord.Id)) {
                Case oldCase = oldCaseMap.get(caseRecord.Id);
                if (caseRecord.Status == 'Closed' && oldCase.Status != caseRecord.Status && caseRecord.RecordTypeId == recordTypeId) {
                    eligibleCaseIds.add(caseRecord.Id);
                }
            }
        }
    
        if (eligibleCaseIds.isEmpty()) return; 
        hasAlreadyRun = true;
    
        Map<Id, Case> caseDetailsMap = new Map<Id, Case> ([SELECT Id, OwnerId, Sales_Booking__c, Existing_Customer_Unit__c, Lead__c, Date_of_Transfer__c, // added by akshay
                                                            Existing_Customer_Unit__r.Project__c, (SELECT Id, Case__c, Sales_Booking__c, Middle_Name__c, Buyer_Type__c, First_Name__c,
                                                           First_Name_Arabic__c, Last_Name__c, Arabic_Last_Name__c, Country_Code__c, Mobile__c, Primary_Party__c,
                                                           Country_of_Residence__c, Arabic_Country_of_Residence__c, Nationality__c, Arabic_Nationality__c,
                                                           Address_Line_1__c, Address_Line_1_Arabic__c, Address_Line_2__c, Address_Line_2_Arabic__c,
                                                           AllCities__c, City_Arabic__c, Postal_Code__c, Trade_License_Expiry_Date__c,
                                                           Trade_License_Number__c, Company__c, Arabic_Company_Name__c, Country_of_Registration__c,
                                                           Company_Registration_Date__c, Company_Registration_Place__c,Email__c,
                                                           UAE_Residence__c, National_ID__c, Passport_Issue_Place__c,Passport_Expiry_Date__c,
                                                           National_Expiry_Date__c, Passport_Number__c, Passport_Issue_Date__c, Emirates_ID__c,
                                                           EId_Issue_Date__c, Emirates_ID_Expiry_Date__c FROM Buyers__r) FROM Case WHERE Id IN :eligibleCaseIds]);

        //v1.1
        //List<Buyer__c> getBuyersDetails = [SELECT Id, Case__c, Sales_Booking__c, Middle_Name__c FROM Buyer__c WHERE Case__c IN :eligibleCaseIds AND Primary_Party__c = TRUE];
        
        Set<Id> newBooking = new Set<Id>();
        for (Case caseDetail : caseDetailsMap.values()) {
            if (caseDetail.Existing_Customer_Unit__c != null && caseDetail.Lead__c != null) {
                Map<String, String> result = createNewBookingFromCustomerUnit(caseDetail.Existing_Customer_Unit__c, caseDetail.Lead__c, caseDetail);
                if (result != null && !result.isEmpty()) {
                    casesToUpdate.add(new Case(
                        Id = caseDetail.Id,
                        New_Sales_Booking__c = result.get('newBooking'),
                        New_Customer_Unit__c = result.get('newUnit')
                    ));
                    //caseToSalesBookingId.put(caseDetail.Id, result.get('newBooking')); //v1.1

                    //v1.1
                    if(caseDetail.Buyers__r != null && !caseDetail.Buyers__r.isEmpty()) {
                        Integer jbCounter = 1;
                        for(Buyer__c buyerRec :caseDetail.Buyers__r) {
                            buyerRec.Sales_Booking__c = result.get('newBooking');
                            buyerRec.Status__c = 'Active';
                            buyerRec.Buyer_Seq__c = buyerRec.Primary_Party__c ? 'PB' : 'JB' + jbCounter++;
                            buyersToUpdate.add(buyerRec);
                            newBooking.add(buyerRec.Sales_Booking__c);
                        }
                    }
                }
            }
        }
        
        //v1.1
        /*
        for (Buyer__c buyer : getBuyersDetails) {
            if (caseToSalesBookingId.containsKey(buyer.Case__c)) {
                buyer.Sales_Booking__c = caseToSalesBookingId.get(buyer.Case__c);
                buyer.Status__c = 'Active';
                buyersToUpdate.add(buyer);
            }
        }
        */
    
        if (!casesToUpdate.isEmpty()) update casesToUpdate;

        if (!buyersToUpdate.isEmpty()) update buyersToUpdate;

        Map<Id, Id> BuyerIdVsAccountIdMap = new Map<Id, Id>();
        BuyerIdVsAccountIdMap = AccountUpsertAndSyncService.findCreateAccountForBuyer(new List<Id>(newBooking));
        AccountUpsertAndSyncService.UpdateAccounTo_BU_SB_CU(BuyerIdVsAccountIdMap);

    }
    
    // Main method to create a new booking from existing Customer Unit
    public static Map<String,String> createNewBookingFromCustomerUnit(Id customerUnitId, Id leadId, Case cs) {
        Map<String,String>  result = new Map<String,String>();
        try {
            // Fetch the existing Customer Unit with all necessary related data
            //Gross_Area_Sq_Ft__c - added by namira for US- 29156
            Customer_Unit__c existingUnit = [SELECT Id, Name, Project__c, Inventory__c, Token_Amount_Number__c, No_of_Bedrooms__c, Unit_Price_Number__c, Building__c,
                       Discount__c, Discount_Amount_Number__c, Other_Charges_Number__c, Selling_Price_Number__c, Registration_Fees_Number__c,
                       Registration_Percent__c, VAT_Amount__c, VAT_Rate__c, VAT_Usages_Type__c, Apartment_Type__c, Registration_Fees_with_VAT__c,
                       Net_Amount_Number__c, EOI_Token_Amount__c, POP_Token_Amount__c, Trade_in_Token_Amount__c, Sales_Booking__r.Lead__c,UnitType__c,Gross_Area_Sq_Ft__c,
                       Sales_Booking__r.Mode_of_Payment__c, Inventory__r.Project__r.Anticipated_Completion_Date__c, Sales_Booking__r.Name,
                       Inventory__r.Unit_Code__c, Inventory__r.Unit_Name__c, Inventory__r.Unit_Price_Number__c, Inventory__r.Token_Amount_Number__c,
                       Inventory__r.Usage_Type__c, Inventory__r.Topology__c FROM Customer_Unit__c WHERE Id = :customerUnitId];

            Sales_Booking__c sbRecord  = [SELECT Id, No_of_Booked_Units__c, Inventory__c, FGR_Thrid_Party__c, List_of_Units__c, Total_Booking_Amount_Number__c, Total_Token_Amount_Paid_Number__c, Deal_Submission_Date__c, 
                                         Project__c, EOI__c, Mode_of_Payment__c, Deal_Expired_Date_and_Time__c, Lead__c, Token_deposit_due_date__c, Sales_Manager__c, Updated_Manager__c, Head_of_Sales__c, 
                                         Updated_HOS__c, Sales_Director__c, Updated_Sales_Director__c, Sales_Executive_1__c, Sales_Executive_2__c, Sales_Executive_3__c, Agency__c, Unregistered_Agency_Name__c, 
                                         JV_name__c, JV_Money_Collected_By__c, JV_Payment__c, Change_in_Sales_Manager__c, Token_Change__c, Payment_Plan_Change__c, Reduction_in_price__c,
                                        (SELECT Id, First_Name__c, Last_Name__c FROM Buyers__r WHERE Primary_Party__c = true) FROM Sales_Booking__c WHERE Id =: existingUnit.Sales_Booking__c LIMIT 1];

            Map<String, SB_Mode_of_Payment_SLAs__mdt> modeofPyamentVMeta = TaskUtility.getModeOfPaymentsMetadata();
            
            Sales_Booking__c newBooking = createSalesBooking(existingUnit, leadId, sbRecord, modeofPyamentVMeta, cs); // Create new Sales Booking
            insert newBooking;
           
            Customer_Unit__c newUnit = createCustomerUnit(existingUnit, newBooking);  // Create new Customer Unit
            insert newUnit;

            
            copyDocuments(existingUnit.Id, newBooking.Id, cs.Id); // Copy Other Charges
            
            copyPaymentPlanNew(existingUnit.Id, newUnit.Id, newBooking.Id, cs); // Copy Payment Plan - added by akshay
            copyDldNew(existingUnit.Id, newUnit.Id, newBooking.Id);
            copyOtherCharges(existingUnit.Id, newUnit.Id, newBooking.Id);
            // Copy Promotions
            // copyPromotions(existingUnit.Id, newUnit.Id, newBooking.Id); commenting this logic as we don't have promotions in place
            
            updateStatus(newUnit, newBooking); // Update status
            result.put('newUnit',newUnit.Id);
            result.put('newBooking',newBooking.Id);

        } catch(Exception e) {
            System.debug('Error creating new booking: ' + e.getMessage() + ' at line ' + e.getLineNumber());
            throw e;
        }
        return result;
    }

    private static void  copyDocuments(Id oldBookingId , Id newBookingId, Id caseId) {
        
        List<ContentDocumentLink> links = [SELECT Id, ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :caseId];
        List<ContentDocumentLink> newLinks = new List<ContentDocumentLink>();
        for(ContentDocumentLink link : links) {
            ContentDocumentLink newLink = link.clone();
            newLink.LinkedEntityId = newBookingId;
            newLinks.add(newLink);
        }
        if(!newLinks.isEmpty()) {
            insert newLinks;
        }
        
        List<DocLink__c> docLinks = [SELECT Document__c FROM DocLink__c WHERE Parent_Record__c = :caseId AND (Deleted__c = false OR Deleted__c = null) AND (Document__r.isDeleted__c = false OR Document__r.isDeleted__c = null) AND Document__r.Upload_Status__c = 'Success'];
        List<DocLink__c> newDocLinks = new List<DocLink__c>();
        for(DocLink__c docLink : docLinks) {
            DocLink__c newDocLink = new DocLink__c();
            newDocLink.Document__c = docLink.Document__c;
            newDocLink.Parent_Record__c = newBookingId;
            newDocLink.Sales_Booking__c = newBookingId;
            newDocLink.Object__c = 'Sales Booking';
            newDocLink.Deleted__c = false;
            newDocLinks.add(newDocLink);
        }
        if(!newDocLinks.isEmpty()) {
            insert newDocLinks;
        }
    }

    private static Sales_Booking__c createSalesBooking(Customer_Unit__c existingUnit, Id leadId, Sales_Booking__c sbRecord, Map<String, SB_Mode_of_Payment_SLAs__mdt> modeofPyamentVMeta, Case cs) {
		Lead ld = new Lead();
        //v1.1
        if(cs.Buyers__r != null && !cs.Buyers__r.isEmpty()) {
            Buyer__c buyRec;
            for(Buyer__c buyer :cs.Buyers__r) {
                if(buyer.Primary_Party__c) buyRec = buyer;
            }

            ld.FirstName = buyRec.First_Name__c;
            ld.LastName = buyRec.Last_Name__c;
            ld.Arabic_First_Name__c = buyRec.First_Name_Arabic__c;
            ld.Arabic_Last_Name__c = buyRec.Arabic_Last_Name__c;
            ld.Email = buyRec.Email__c;
            ld.MobilePhone = buyRec.Mobile__c;
            ld.Mobile_Country_Code__c = buyRec.Country_Code__c;
            ld.Country_of_Residence__c = buyRec.Country_of_Residence__c;
            ld.Nationality__c = buyRec.Nationality__c;
            ld.Arabic_Nationality__c = buyRec.Arabic_Nationality__c;
            ld.Address_Line_1__c = buyRec.Address_Line_1__c;
            ld.Arabic_Address_Line_1__c = buyRec.Address_Line_1_Arabic__c;
            ld.Address_Line_2__c = buyRec.Address_Line_2__c;
            ld.Arabic_Address_Line_2__c = buyRec.Address_Line_2_Arabic__c;
            ld.AllCities__c = buyRec.AllCities__c;
            ld.Arabic_City__c = buyRec.City_Arabic__c;
            ld.Postal_Code__c = buyRec.Postal_Code__c;
            ld.Trade_License_Expiry_Date__c = buyRec.Trade_License_Expiry_Date__c;
            ld.Trade_License_Number__c = buyRec.Trade_License_Number__c;
            ld.Company = buyRec.Company__c;
            ld.Arabic_Company_Name__c = buyRec.Arabic_Company_Name__c;
            ld.Company_Registration_Date__c = buyRec.Company_Registration_Date__c;
            ld.Company_Registration_Place__c = buyRec.Company_Registration_Place__c;
            ld.Country_of_Registration__c = buyRec.Country_of_Registration__c;
            ld.UAE_Resident__c = buyRec.UAE_Residence__c;
            ld.National_ID__c = buyRec.National_ID__c;
            ld.National_Id_Expiry_Date__c = buyRec.National_Expiry_Date__c;
            ld.Passport_Issue_Place__c = buyRec.Passport_Issue_Place__c;
            ld.Passport_Expiry_Date__c = buyRec.Passport_Expiry_Date__c;
            ld.Passport__c = buyRec.Passport_Number__c;
            ld.Passport_Issue_Date__c = buyRec.Passport_Issue_Date__c;
            String recordTypeName = buyRec.Buyer_Type__c == 'Individual' ? 'Person_Lead' : 'Business_Lead';
            ld.RecordTypeId = Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName().get(recordTypeName).getRecordTypeId();
            ld.Status = 'Closed Won';
            ld.LeadSource = 'Resale' ; //Venkatesh
            insert ld;
        }

        Sales_Booking__c booking = new Sales_Booking__c();
        booking.No_of_Booked_Units__c = 1;
        booking.List_of_Units__c = existingUnit.Inventory__r.Unit_Code__c;
        booking.Total_Booking_Amount_Number__c = existingUnit.Unit_Price_Number__c;
        booking.Deal_Submission_Date__c = cs.Date_of_Transfer__c != null ? cs.Date_of_Transfer__c.date() : Date.today(); // Added By Akshay - Reservation date derived from Date of Transfer on Resale Case
        booking.Project__c = existingUnit.Project__c;
        booking.Lead__c = ld.Id;
        booking.SPA_Status__c = null;
        booking.Booking_Type__c = 'Resale';

        booking.Inventory__c = sbRecord.Inventory__c;
        booking.FGR_Thrid_Party__c = sbRecord.FGR_Thrid_Party__c;    
        booking.Sales_Executive_1__c = cs.OwnerId;

        //v1.2
        if(cs.OwnerId != null && cs.OwnerId.getSObjectType() == User.sObjectType) {
            User salesExec1 = [SELECT Id, ManagerId,Manager.ManagerId FROM User WHERE Id = :cs.OwnerId LIMIT 1];
            booking.Sales_Manager__c = salesExec1?.ManagerId;
            booking.Head_of_Sales__c = salesExec1?.Manager?.ManagerId;
        }

        booking.JV_name__c = sbRecord.JV_name__c;
        booking.JV_Money_Collected_By__c = sbRecord.JV_Money_Collected_By__c;
        booking.JV_Payment__c = sbRecord.JV_Payment__c;
        return booking;
    }

    private static Customer_Unit__c createCustomerUnit(Customer_Unit__c existingUnit, Sales_Booking__c newBooking) {
        Customer_Unit__c unit = new Customer_Unit__c();
        unit.Sales_Booking__c = newBooking.Id;
        unit.Inventory__c = existingUnit.Inventory__c;
        unit.Name = existingUnit.Inventory__r.Unit_Name__c != null ? existingUnit.Inventory__r.Unit_Name__c : existingUnit.Name;
        unit.Project__c = existingUnit.Project__c;
        unit.Token_Amount_Number__c = existingUnit.Token_Amount_Number__c;
        unit.No_of_Bedrooms__c = existingUnit.No_of_Bedrooms__c;
        unit.Unit_Price_Number__c = existingUnit.Unit_Price_Number__c;
        unit.Building__c = existingUnit.Building__c;
        unit.Discount__c = existingUnit.Discount__c;
        unit.Discount_Amount_Number__c = existingUnit.Discount_Amount_Number__c;
        unit.Other_Charges_Number__c = existingUnit.Other_Charges_Number__c;
        unit.Selling_Price_Number__c = existingUnit.Selling_Price_Number__c;
        unit.Registration_Fees_Number__c = existingUnit.Registration_Fees_Number__c;
        unit.Registration_Percent__c = existingUnit.Registration_Percent__c;
        unit.VAT_Amount__c = existingUnit.VAT_Amount__c;
        unit.VAT_Rate__c = existingUnit.VAT_Rate__c;
        unit.VAT_Usages_Type__c = existingUnit.VAT_Usages_Type__c;
        unit.Apartment_Type__c = existingUnit.Apartment_Type__c;
        unit.Registration_Fees_with_VAT__c = existingUnit.Registration_Fees_with_VAT__c;
        unit.Net_Amount_Number__c = existingUnit.Net_Amount_Number__c;
        unit.EOI_Token_Amount__c = existingUnit.EOI_Token_Amount__c;
        unit.POP_Token_Amount__c = existingUnit.POP_Token_Amount__c;
        unit.Trade_in_Token_Amount__c = existingUnit.Trade_in_Token_Amount__c;
        unit.UnitType__c =  existingUnit.UnitType__c;
        unit.Gross_Area_Sq_Ft__c = existingUnit.Gross_Area_Sq_Ft__c;//added by namira for US-29156
        unit.SPA_Anticipated_Completion_Date__c = existingUnit.Inventory__r.Project__r.Anticipated_Completion_Date__c;
        return unit;
    }

    public static void copyOtherCharges(Id sourceUnitId, Id targetUnitId, Id newBookingId) {
        List<Customer_Unit_Other_Charges__c> existingCharges = [SELECT Charges_Name__c, Other_Charge__c, Amount__c, Type__c, Rate__c, VAT_Rate__c, Immediate_Registration_fees__c, Amount_Exc_VAT__c FROM Customer_Unit_Other_Charges__c WHERE Customer_Unit__c =:sourceUnitId];
        List<Customer_Unit_Other_Charges__c> newCharges = new List<Customer_Unit_Other_Charges__c>();
        for(Customer_Unit_Other_Charges__c charge :existingCharges) {
            Customer_Unit_Other_Charges__c newCharge = charge.clone(false, true, false, false);
            newCharge.Customer_Unit__c = targetUnitId;
            newCharge.Sales_Booking__c = newBookingId;
            newCharges.add(newCharge);
        }
        if(!newCharges.isEmpty()) {
            System.debug('newCharges ==>'+ newCharges);
            insert newCharges;
        }
    }
    
    /*
    private static void copyPaymentPlan(Id sourceUnitId, Id targetUnitId, Id newBookingId) {
        Savepoint sp = Database.setSavepoint();
        try {
            // Get Immediate Payment Milestone
            Payment_Milestones__c immediateMilestone = [SELECT Id, Name, Milestone_Event__c FROM Payment_Milestones__c WHERE Milestone_Event__c = 'Immediate' LIMIT 1];
    
            // Copy Selected Payment Plan
            Selected_Payment_Plan__c existingPlan ;
            
            List<Selected_Payment_Plan__c> lstSPP = [SELECT Payment_Plan__c, Version__c, Sales_Booking__c FROM Selected_Payment_Plan__c WHERE Customer_Unit__c = :sourceUnitId AND Is_Active__c = true LIMIT 1];
            
            if(lstSPP != null && lstSPP.size() > 0){
                existingPlan = lstSPP[0];
            }
    
            if(existingPlan != null && immediateMilestone != null) {
                Selected_Payment_Plan__c newPlan = new Selected_Payment_Plan__c(
                    Sales_Booking__c = newBookingId,
                    Customer_Unit__c = targetUnitId,
                    Payment_Plan__c = existingPlan.Payment_Plan__c,
                    Is_Active__c = true,
                    Version__c = 1
                );
                insert newPlan;
    
                // Copy Aggregated Payment Line Items
                List<Aggregated_Payment_Line_Item__c> existingAggItems = [SELECT Installment__c, Percent__c, Due_Type__c, Payment_Date__c, Payment_Milestone__c
                    FROM Aggregated_Payment_Line_Item__c WHERE Sales_Booking__c = :existingPlan.Sales_Booking__c
                    AND Is_Active__c = true
                ];
    
                // Create lists and maps to store items
                List<Aggregated_Payment_Line_Item__c> regularAggItems = new List<Aggregated_Payment_Line_Item__c>();
                Map<String, Aggregated_Payment_Line_Item__c> oldToNewAggItemMap = new Map<String, Aggregated_Payment_Line_Item__c>();
                Aggregated_Payment_Line_Item__c dpAggregatedItem;
    
                // Clone items and separate DP from regular items
                for(Aggregated_Payment_Line_Item__c item : existingAggItems) {
                    if(item.Installment__c == 'DP') {
                        dpAggregatedItem = item.clone(false, true, false, false);
                        dpAggregatedItem.Sales_Booking__c = newBookingId;
                        dpAggregatedItem.Invoice_Generated__c = false;
                        dpAggregatedItem.Version__c = 1;
                        dpAggregatedItem.Payment_Date__c = Date.today();
                        dpAggregatedItem.Payment_Milestone__c = immediateMilestone.Id;
                    } else {
                        Aggregated_Payment_Line_Item__c clonedItem = item.clone(false, true, false, false);
                        clonedItem.Sales_Booking__c = newBookingId;
                        clonedItem.Invoice_Generated__c = false;
                        clonedItem.Version__c = 1;
                        regularAggItems.add(clonedItem);
                        oldToNewAggItemMap.put(item.Installment__c, clonedItem);
                    }
                }
    
                // Sort regular aggregated items by payment date in descending order
                regularAggItems.sort();
                
                // Reassign installment numbers for aggregated items
                for(Integer i = 0; i < regularAggItems.size(); i++) {
                    Aggregated_Payment_Line_Item__c agg = regularAggItems[i];
                    if(i == 0) {
                        // First item (latest date) gets I0001
                        agg.Installment__c = 'I0001';
                        agg.Payment_Date__c = Date.today();
                        agg.Payment_Milestone__c = immediateMilestone.Id;
                    } else {
                        // Others get sequential numbers
                        agg.Installment__c = 'I000' + (i + 1);
                    }
                }
    
                // Insert DP aggregated item
                if(dpAggregatedItem != null) {
                    insert dpAggregatedItem;
                }
    
                // Insert regular aggregated items
                if(!regularAggItems.isEmpty()) {
                    insert regularAggItems;
                }
    
                // Handle Payment Line Items
                List<Payment_Line_Item__c> existingLineItems = [SELECT Installment__c, Due_Amount_Number__c, Resale_Eligible_For_Merge__c, Milestone__c, Percent__c, Due_Type__c, Balance_to_Pay__c,
                           Payment_Date__c, Invoice_Generated__c, Accelerated_Payment_Plan__c FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c = :existingPlan.Id];
                
                // Separate items
                Payment_Line_Item__c dpItem;
                List<Payment_Line_Item__c> itemsToMerge = new List<Payment_Line_Item__c>();
                List<Payment_Line_Item__c> regularItems = new List<Payment_Line_Item__c>();
                
                for(Payment_Line_Item__c item :existingLineItems) {
                    if(item.Installment__c == 'DP') {
                        dpItem = item;
                    } else if(item.Resale_Eligible_For_Merge__c) {
                        itemsToMerge.add(item);
                    } else {
                        regularItems.add(item);
                    }
                    
                    // else if(item.Invoice_Generated__c && item.Balance_to_Pay__c == 0) {
                    //     itemsToMerge.add(item);
                    // } 
                }
    
                // Calculate merged totals
                Decimal totalAmount = dpItem.Due_Amount_Number__c;
                Decimal totalPercent = dpItem.Percent__c;
                
                for(Payment_Line_Item__c item : itemsToMerge) {
                    totalAmount += item.Due_Amount_Number__c;
                    totalPercent += item.Percent__c;
                }
    
                // Create merged DP payment line item
                Payment_Line_Item__c mergedDP = new Payment_Line_Item__c(
                    Selected_Payment_Plan__c = newPlan.Id,
                    Installment__c = 'DP',
                    Due_Amount_Number__c = totalAmount,
                    Percent__c = totalPercent,
                    Invoice_Generated__c = false,
                    Payment_Date__c = Date.today(),
                    Due_Type__c = dpItem.Due_Type__c,
                    Milestone__c = immediateMilestone.Id,
                    CF_from_Old_SB__c = true
                );
                mergedDP.Aggregated_Payment_Line_Item__c = dpAggregatedItem?.Id;
                // Create list for all new line items
                List<Payment_Line_Item__c> newLineItems = new List<Payment_Line_Item__c>();
                newLineItems.add(mergedDP);
                
                // Sort regular items by payment date in descending order
                regularItems.sort();
                
                // Create map for new aggregated items
                Map<String, Id> newInstallmentToAggId = new Map<String, Id>();
                for(Aggregated_Payment_Line_Item__c agg : regularAggItems) {
                    newInstallmentToAggId.put(agg.Installment__c, agg.Id);
                }
                for (Integer i = 0; i < regularItems.size(); i++) {
                    Payment_Line_Item__c item = regularItems[i];
                    Payment_Line_Item__c newItem = item.clone(false, true, false, false);
                    newItem.Selected_Payment_Plan__c = newPlan.Id;
                    newItem.Invoice_Generated__c = false;
                    
                    // Pad the number with zeroes and assign it to Installment__c
                    String paddedNumber = 'I' + padLeft(String.valueOf(i + 1), 4, '0');
                    
                    if (i == 0) {
                        // Latest payment gets I0001
                        system.debug('2-->GM-->:I0001');
                        newItem.Installment__c = 'I0001';
                        newItem.Payment_Date__c = Date.today();
                        newItem.Milestone__c = immediateMilestone.Id;
                    } else {
                        System.debug('Subsequent Installment: ' + paddedNumber);
                        newItem.Installment__c = paddedNumber;
                    }
                    
                    newItem.Aggregated_Payment_Line_Item__c = newInstallmentToAggId.get(newItem.Installment__c);
                    newItem.CF_from_Old_SB__c = true;
                    newLineItems.add(newItem);
                }
                // Process regular items with new installment numbers
                /*
                for(Integer i = 0; i < regularItems.size(); i++) {
                    Payment_Line_Item__c item = regularItems[i];
                    Payment_Line_Item__c newItem = item.clone(false, true, false, false);
                    newItem.Selected_Payment_Plan__c = newPlan.Id;
                    newItem.Invoice_Generated__c = false;
                    
                    if(i == 0) {
                        // Latest payment gets I0001
                        system.debug('2-->GM-->:I0001');
                        newItem.Installment__c = 'I0001';
                        newItem.Payment_Date__c = Date.today();
                        newItem.Milestone__c = immediateMilestone.Id;
                    } else {
                        system.debug('2-->GM-->else');
                        newItem.Installment__c = 'I000' + (i + 1);
                    }
                    
                    newItem.Aggregated_Payment_Line_Item__c = newInstallmentToAggId.get(newItem.Installment__c);
                    newLineItems.add(newItem);
                }
    
                if(!newLineItems.isEmpty()) {
                    insert newLineItems;
                }
            }
        } catch(Exception e) {
            Database.rollback(sp);
            throw e;
        }
    } */

    /***********************************************************************************************************************************************************************/
    private static String padLeftNew(String input, Integer length, String padChar) {
        if (input == null) return null;
        if (input.length() >= length) return input;
        
        String padding = '';
        for (Integer i = 0; i < length - input.length(); i++) {
            padding += padChar;
        }
        return padding + input;
    }

    public static void copyPaymentPlanNew(Id sourceUnitId, Id targetUnitId, Id newBookingId, Case cs) { // added by akshay
        Savepoint sp = Database.setSavepoint();
        Decimal VAT_RATE = 0;
        try {
            Payment_Milestones__c immediateMilestone = [SELECT Id, Name, Milestone_Event__c FROM Payment_Milestones__c WHERE Milestone_Event__c = 'Immediate' LIMIT 1];
            Selected_Payment_Plan__c existingPlan;
            List<Selected_Payment_Plan__c> lstSPP = [SELECT Id, Payment_Plan__c, Version__c, Sales_Booking__c FROM Selected_Payment_Plan__c WHERE Customer_Unit__c =:sourceUnitId AND Is_Active__c = true AND Payment_Plan__r.DP_Plan__c = FALSE LIMIT 1];
            if(lstSPP != null && lstSPP.size() > 0) {
                existingPlan = lstSPP[0];
            }

            Boolean applyVAT = false;
            List<Customer_Unit__c> cuList = [SELECT Id, Inventory__c, Inventory__r.Topology__c FROM Customer_Unit__c WHERE Id =:sourceUnitId LIMIT 1];
            if(String.isNotBlank(cuList[0].Inventory__c)) {
                if(cuList[0].Inventory__r.Topology__c == 'Commercial' || cuList[0].Inventory__r.Topology__c == 'Retail' || cuList[0].Inventory__r.Topology__c == 'Commercial Office') {
                    applyVAT = true;
                }
            }

            if(applyVAT) VAT_RATE = Decimal.ValueOf(System.Label.Vat_Rate);

            if(existingPlan != null && immediateMilestone != null) {
                Selected_Payment_Plan__c newPlan = new Selected_Payment_Plan__c (Sales_Booking__c = newBookingId, Customer_Unit__c = targetUnitId, Payment_Plan__c = existingPlan.Payment_Plan__c, Is_Active__c = true, Version__c = 1);
                INSERT newPlan;

                List<Payment_Line_Item__c> existingLineItems = [SELECT Id, Installment__c, Due_Amount_Number__c, Resale_Eligible_For_Merge__c, Milestone__c, Percent__c, Due_Type__c, Balance_to_Pay__c, Payment_Date__c, Invoice_Generated__c, Accelerated_Payment_Plan__c 
                                                                FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c =:existingPlan.Id];
                
                Date transferDate = cs.Date_of_Transfer__c != null ? cs.Date_of_Transfer__c.date() : Date.today(); // added by akshay

                List<Payment_Line_Item__c> itemsToMerge = new List<Payment_Line_Item__c>();
                Set<Id> regularItemIds = new Set<Id>();
                for(Payment_Line_Item__c item :existingLineItems) {
                    if(item.Payment_Date__c != null && item.Payment_Date__c <= transferDate) {
                        itemsToMerge.add(item);
                    } else {
                        regularItemIds.add(item.Id);
                    }
                }
                List<Payment_Line_Item__c> sortedRegularItems = [SELECT Installment__c, Due_Amount_Number__c, Resale_Eligible_For_Merge__c, Milestone__c, Percent__c, Due_Type__c, Balance_to_Pay__c, Payment_Date__c, Invoice_Generated__c, Accelerated_Payment_Plan__c 
                                                                FROM Payment_Line_Item__c WHERE Id IN :regularItemIds ORDER BY Installment__c ASC];

                Decimal totalAmount = 0;
                Decimal totalPercent = 0;
                
                for(Payment_Line_Item__c item : itemsToMerge) {
                    totalAmount += item.Due_Amount_Number__c;
                    totalPercent += item.Percent__c;
                }

                List<Payment_Line_Item__c> newLineItems = new List<Payment_Line_Item__c>();
                Payment_Line_Item__c sourceForMergedDP = !itemsToMerge.isEmpty() ? itemsToMerge[0] : null;
                if(sourceForMergedDP != null) {
                    Payment_Line_Item__c mergedDP = new Payment_Line_Item__c(
                        Selected_Payment_Plan__c = newPlan.Id,
                        Installment__c = 'DP',
                        Due_Amount_Number__c = totalAmount,
                        Percent__c = totalPercent,
                        Invoice_Generated__c = false,
                        Payment_Date__c = transferDate,
                        Due_Type__c = sourceForMergedDP.Due_Type__c,
                        Milestone__c = immediateMilestone.Id,
                        CF_from_Old_SB__c = true,
                        Resale_Eligible_For_Merge__c = false,
                        VAT_Rate__c = VAT_RATE
                    );
                    
                    newLineItems.add(mergedDP);
                }

                Integer nonDpCounter = 1;

                for (Integer i = 0; i < sortedRegularItems.size(); i++) {
                    Payment_Line_Item__c item = sortedRegularItems[i];
                    Payment_Line_Item__c newItem = item.clone(false, true, false, false);
                    newItem.Selected_Payment_Plan__c = newPlan.Id;
                    newItem.Invoice_Generated__c = false;

                    if(newItem.Installment__c != 'DP') {

                     String paddedNumber = 'I' + padLeftNew(String.valueOf(nonDpCounter), 4, '0');
                     if (i == 0) {
                        newItem.Installment__c = 'I0001';
                     } else {
                        newItem.Installment__c = paddedNumber;
                     }
                        
                    nonDpCounter++;
                  }
                    newItem.Resale_Eligible_For_Merge__c = false;
                    newItem.CF_from_Old_SB__c = true;
                    newItem.VAT_Rate__c = VAT_RATE;
                    newLineItems.add(newItem);
                } 
                if(!newLineItems.isEmpty()) {
                    insert newLineItems;
                }
            }
        }  catch(Exception e) {
            Database.rollback(sp);
            throw e;
        }
    }
    /***********************************************************************************************************************************************************************/
    public static void copyDldNew(Id sourceUnitId, Id targetUnitId, Id newBookingId) {
        Savepoint sp = Database.setSavepoint();
        try {
            Selected_Payment_Plan__c existingPlan;
            List<Selected_Payment_Plan__c> lstSPP = [SELECT Payment_Plan__c, Version__c, Sales_Booking__c FROM Selected_Payment_Plan__c WHERE Customer_Unit__c =:sourceUnitId AND Status__c = 'Active' AND Payment_Plan__r.DP_Plan__c = TRUE LIMIT 1];
            
            if(lstSPP != null && lstSPP.size() > 0) {
                existingPlan = lstSPP[0];
            }

            if(existingPlan != null) {
                Selected_Payment_Plan__c newPlan = new Selected_Payment_Plan__c (Sales_Booking__c = newBookingId, Customer_Unit__c = targetUnitId, Payment_Plan__c = existingPlan.Payment_Plan__c, Version__c = 1);
                INSERT newPlan;

                List<Payment_Line_Item__c> existingLineItems = [SELECT Id, Installment__c, Due_Amount_Number__c, Resale_Eligible_For_Merge__c, Milestone__c, Percent__c, Due_Type__c, Balance_to_Pay__c, Payment_Date__c, Invoice_Generated__c, Accelerated_Payment_Plan__c 
                                                                FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c =:existingPlan.Id];
                
                List<Payment_Line_Item__c> newLineItems = new List<Payment_Line_Item__c>();
                for (Integer i = 0; i < existingLineItems.size(); i++) {
                    Payment_Line_Item__c item = existingLineItems[i];
                    Payment_Line_Item__c newItem = item.clone(false, true, false, false);
                    if(newItem.Installment__c == 'DP') {
                        newItem.Payment_Date__c = System.Today();
                    }
                    newItem.Selected_Payment_Plan__c = newPlan.Id;
                    newItem.Invoice_Generated__c = false;
                    newItem.CF_from_Old_SB__c = true;
                    newLineItems.add(newItem);
                } 
                if(!newLineItems.isEmpty()) {
                    insert newLineItems;
                }
            }
        }  catch(Exception e) {
            Database.rollback(sp);
            throw e;
        }
    }
    
    private static void copyPromotions(Id sourceUnitId, Id targetUnitId, Id newBookingId) {
        List<Promotion_Offered__c> existingPromotions = [SELECT Promotion__c FROM Promotion_Offered__c WHERE Customer_Unit__c =:sourceUnitId];

        List<Promotion_Offered__c> newPromotions = new List<Promotion_Offered__c>();
        for(Promotion_Offered__c promo : existingPromotions) {
            newPromotions.add(new Promotion_Offered__c(
                Promotion__c = promo.Promotion__c,
                Customer_Unit__c = targetUnitId,
                Sales_Booking__c = newBookingId
            ));
        }

        if(!newPromotions.isEmpty()) {
            insert newPromotions;
        }
    }

    private static void updateStatus(Customer_Unit__c unit, Sales_Booking__c booking) {
        unit.Customer_Code__c = unit.Customer_Unit_Code__c;
        unit.Status__c = 'Assignment Initiated';
        booking.Deal_status__c = 'AML Verification In Progress';
        update unit;
        update booking;
    }

    //Commented by Komal S as this method is not required
    /*public static void createInvoiceHeader (Id SbId) {

        set<Id>  salesBookingIds = new set<Id>();
        salesBookingIds.add(SbId);

        TaskTriggerHandler tskHdlr = new TaskTriggerHandler();
       
         // Get all required data in single queries
         Map<Id,String> maptransIdSFName = new Map<Id,String>();
         Map<Id, Payment_Line_Item__c> dpPaymentTermMap = tskHdlr.getDownPaymentTerms(salesBookingIds);
         Set<Id> projectIds = new Set<Id>();
         for (Payment_Line_Item__c itr : dpPaymentTermMap.values()) {
             if(itr.Selected_Payment_Plan__r?.Customer_Unit__r?.Project__c != null){
                 projectIds.add(itr.Selected_Payment_Plan__r.Customer_Unit__r.Project__c);
             }
         }

         Map<Id, Map<String, Transaction_Type__c>> transactionTypeMap = tskHdlr.getTransactionTypes(projectIds);
         List<Customer_Unit_Other_Charges__c> otherCharges = tskHdlr.getOtherCharges(salesBookingIds,projectIds);
         
         List<Invoice__c> invoiceListToInsert = new List<Invoice__c>();
         List<Invoice_Item__c> invoiceItemListToInsert = new List<Invoice_Item__c>();
         List<Payment_Line_Item__c> pliRecordsToUpdate = new List<Payment_Line_Item__c>();

         // Process Down Payment Invoices
        for(Payment_Line_Item__c pli : dpPaymentTermMap.values()) {
           Invoice__c inv = tskHdlr.createDownPaymentInvoice(pli,transactionTypeMap,maptransIdSFName);
            invoiceListToInsert.add(inv);
            pli.Invoice_Generated__c = true;
            pliRecordsToUpdate.add(pli); 
        }
        
        // Process Other Charges Invoices
        for(Customer_Unit_Other_Charges__c oc : otherCharges) {
            Invoice__c inv = tskHdlr.createOtherChargeInvoice(oc,transactionTypeMap,maptransIdSFName);
            invoiceListToInsert.add(inv); 
        }
        
        if(!invoiceListToInsert.isEmpty()) {
            insert invoiceListToInsert;
            
            // Create Invoice Items
            for(Invoice__c inv : invoiceListToInsert) {
                if(inv.DP_Invoice__c) {
                    tskHdlr.createDownPaymentInvoiceItem(inv, dpPaymentTermMap.get(inv.Payment_Term__c), transactionTypeMap, invoiceItemListToInsert, maptransIdSFName);
                } else if(inv.Additional_Charges__c != null ) {
                    tskHdlr.createOtherChargeInvoiceItem(inv, otherCharges, invoiceItemListToInsert, maptransIdSFName);
                }
            }
            for(Invoice_Item__c initm :invoiceItemListToInsert){
                System.debug('test=='+initm.Invoice__r.Invoice_Description__c);
            }
            insert invoiceItemListToInsert;

            List<Invoice_Item__c> invoiceItemListToupdate = [Select id,Invoice__r.Invoice_Description__c,Due_Amount_Number__c,Paid_Amount__c from Invoice_Item__c where id in:invoiceItemListToInsert ];
            System.debug('invoiceItemListToupdate=='+invoiceItemListToupdate);
            for(Invoice_Item__c upitem:invoiceItemListToupdate){
                if (upitem.Invoice__r.Invoice_Description__c == 'DP' ) {
                    upitem.Paid_Amount__c = upitem.Due_Amount_Number__c;
                }
            }
            update invoiceItemListToupdate;
                 
            update pliRecordsToUpdate;
        }
    }*/
    public Static String padLeft(String input, Integer length, String padChar) {
        if (padChar == null || padChar.length() != 1) {
            throw new IllegalArgumentException('padChar must be a single character.');
        }
        while (input.length() < length) {
            input = padChar + input;
        }
        return input;
    }

    public static Credit_Memo__c createCreditMemo(Id projectId, Id newSalesBookingId, Id newCustomerUnitId, Id existingCustomerUnitId, Id caseId) {
        try {
            Transaction_Type__c txType = [
                SELECT Id, Project__c, Transaction_Category__c, Transaction_Type_Description__c, SF_Transaction_Type_Name__c
                FROM Transaction_Type__c
                WHERE SF_Transaction_Type_Name__c = 'Transfer from Other Unit'
                AND Transaction_Category__c = 'Credit Note'
                AND Project__c = :projectId
                LIMIT 1
            ];
            Customer_Unit__c extCu = [SELECT Id, Paid_Amount__c FROM Customer_Unit__c WHERE Id = :existingCustomerUnitId];

            // Create Credit Memo
            Credit_Memo__c cdMemo = new Credit_Memo__c();
            cdMemo.Applied_Amount_Number__c = extCu.Paid_Amount__c;
            cdMemo.Case__c = caseId;
            cdMemo.Sales_Booking__c = newSalesBookingId;
            cdMemo.Customer_Unit__c = newCustomerUnitId;
            cdMemo.Transaction_Type__c = txType.Id;
            cdMemo.GL_Date__c = System.Today();
            cdMemo.Credit_Memo_Type__c = 'Fund Transfer';
            cdMemo.Credit_Memo_Date__c = System.Today();
            cdMemo.Currency__c = 'AED';
            cdMemo.Exchange_Rate__c = 1;
    
            return cdMemo;
        } catch (Exception e) {
            System.debug('Error in createCreditMemo: ' + e.getMessage());
            return null;
        }
    }
    //added by Namira
    public static Map<Id,List<Id>> requiredInvoiceCreationAndApplication(Set<Id> caseIds){

        Map<Id,List<Id>> result = new Map<Id,List<Id>>();
        if(caseIds == null || caseIds.isEmpty()) return result;

        List<Case> cases = [SELECT Id, Amount_Finance__c, New_Sales_Booking__c, New_Customer_Unit__c FROM Case WHERE Id IN :caseIds];

        Map<Id,Case> validCases = new Map<Id,Case>();
        Set<Id> unitIds = new Set<Id>();
        Set<Id> bookingIds = new Set<Id>();

        for(Case cs : cases){
            if(cs.Amount_Finance__c == null || cs.Amount_Finance__c <= 0) continue;

            validCases.put(cs.Id, cs);

            if(cs.New_Customer_Unit__c != null)
                unitIds.add(cs.New_Customer_Unit__c);
            else if(cs.New_Sales_Booking__c != null)
                bookingIds.add(cs.New_Sales_Booking__c);
        }

        if(validCases.isEmpty()) return result;

        List<Payment_Line_Item__c> plis = [SELECT Id, Due_Amount_Number__c, Payment_Date__c, Selected_Payment_Plan__r.Customer_Unit__c, Selected_Payment_Plan__r.Sales_Booking__c
                                           FROM Payment_Line_Item__c
                                           WHERE Selected_Payment_Plan__r.Is_Active__c = true
                                           AND Invoice_Generated__c = false
                                           AND (Selected_Payment_Plan__r.Customer_Unit__c IN :unitIds OR Selected_Payment_Plan__r.Sales_Booking__c IN :bookingIds)
                                           ORDER BY Payment_Date__c DESC, Installment__c DESC];

        Map<Id,List<Payment_Line_Item__c>> unitMap = new Map<Id,List<Payment_Line_Item__c>>();
        Map<Id,List<Payment_Line_Item__c>> bookingMap = new Map<Id,List<Payment_Line_Item__c>>();

        for(Payment_Line_Item__c pli : plis){

            if(pli.Selected_Payment_Plan__r.Customer_Unit__c != null){
                if(!unitMap.containsKey(pli.Selected_Payment_Plan__r.Customer_Unit__c))
                    unitMap.put(pli.Selected_Payment_Plan__r.Customer_Unit__c,new List<Payment_Line_Item__c>());

                unitMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__c).add(pli);
            }

            if(pli.Selected_Payment_Plan__r.Sales_Booking__c != null){
                if(!bookingMap.containsKey(pli.Selected_Payment_Plan__r.Sales_Booking__c))
                    bookingMap.put(pli.Selected_Payment_Plan__r.Sales_Booking__c,new List<Payment_Line_Item__c>());

                bookingMap.get(pli.Selected_Payment_Plan__r.Sales_Booking__c).add(pli);
            }
        }

        List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
        Boolean oldFlag = CreateInvoiceController.byPassQuery;

        try{
            CreateInvoiceController.byPassQuery = true;

            for(Case cs : validCases.values()){

                List<Payment_Line_Item__c> related =
                    cs.New_Customer_Unit__c != null
                    ? unitMap.get(cs.New_Customer_Unit__c)
                    : bookingMap.get(cs.New_Sales_Booking__c);

                if(related == null || related.isEmpty()) continue;

                List<String> pliIds = getRequiredPaymentLineItemIds(cs.Amount_Finance__c, related);

                if(pliIds.isEmpty()) continue;

                Map<Id,Id> invoiceMap =
                    CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(pliIds,true);

                List<Id> ids = new List<Id>();

                for(String pliId : pliIds){
                    Id invId = invoiceMap.get(Id.valueOf(pliId));
                    if(invId != null){
                        ids.add(invId);
                        invoicesToUpdate.add(new Invoice__c(Id=invId, Case__c=cs.Id));
                    }
                }

                if(!ids.isEmpty()) result.put(cs.Id, ids);
            }

            if(!invoicesToUpdate.isEmpty())
                update invoicesToUpdate;

        } finally{
            CreateInvoiceController.byPassQuery = oldFlag;
        }

        return result;
    }

    public static List<String> getRequiredPaymentLineItemIds(Decimal caseAmount, List<Payment_Line_Item__c> paymentLineItems){
        List<String> paymentLineItemIds = new List<String>();
        if(caseAmount == null || caseAmount <= 0 || paymentLineItems == null || paymentLineItems.isEmpty()){
            return paymentLineItemIds;
        }

        Decimal total = 0;

        for(Payment_Line_Item__c pli : paymentLineItems){
            Decimal amt = pli.Due_Amount_Number__c == null ? 0 : pli.Due_Amount_Number__c;
            if(amt <= 0) continue;

            paymentLineItemIds.add((String) pli.Id);
            total += amt;

            if(total >= caseAmount) break;
        }

        return paymentLineItemIds;
    }
}