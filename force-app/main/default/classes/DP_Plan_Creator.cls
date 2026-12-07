public class DP_Plan_Creator {
    
    /**
     * Creates DP Plans for the given customer unit IDs
     * @param customerUnitIds List of Customer_Unit__c IDs
     */
    @future
    public static void createDPPlanAsync(Set<Id> customerUnitIds) {
        createDPPlan(customerUnitIds);
    }

    public static void createDPPlan(Set<Id> customerUnitIds) {
        // Fetch Customer Units with all needed fields
        List<Customer_Unit__c> customerUnits = [
            SELECT Id, Sales_Booking__c, Payment_Plan__c, Inventory__r.Building__c, Unit_Price_Number__c, Selling_Price_Number__c
            FROM Customer_Unit__c
            WHERE Id IN :customerUnitIds AND Selling_Price_Number__c != null
        ];
        
        if(customerUnits.isEmpty()) {
            return;
        }

        // Collect building IDs from customer units
        Set<Id> buildingIds = new Set<Id>();
        Map<Id, Id> cuIdToSalesBookingId = new Map<Id, Id>();
        Map<Id, Decimal> cuIdToSellingPrice = new Map<Id, Decimal>();
        Map<Id, Id> cuIdToBuildingId = new Map<Id, Id>();
        
        for(Customer_Unit__c cu : customerUnits) {
            Id buildingId = cu.Inventory__r.Building__c;
            buildingIds.add(buildingId);
            cuIdToSalesBookingId.put(cu.Id, cu.Sales_Booking__c);
            cuIdToSellingPrice.put(cu.Id, cu.Selling_Price_Number__c);
            cuIdToBuildingId.put(cu.Id, buildingId);
        }
        
        // Get milestone mappings - query once outside the loop
        Map<Id, String> milestoneIdToMilestoneName = new Map<Id, String>();
        Map<Id, String> milestoneIdToEventType = new Map<Id, String>();
        Map<Id, Decimal> milestoneIdToMilestoneMonths = new Map<Id, Decimal>();
        Map<Id, Decimal> milestoneIdToMilestoneDays = new Map<Id, Decimal>();
        
        for(Payment_Milestones__c payMS : [SELECT Id, Days__c, Name, Milestone_Event__c, Event_Type__c, Months__c 
                                          FROM Payment_Milestones__c]) {
            milestoneIdToEventType.put(payMS.Id, payMS.Event_Type__c);
            milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
            milestoneIdToMilestoneMonths.put(payMS.Id, payMS.Months__c);
            milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
        }

        // Get Payment Plans with schedules for relevant buildings
        Map<Id, Payment_Plan__c> buildingIdToPaymentPlan = new Map<Id, Payment_Plan__c>();
        
        for(Payment_Plan__c pp : [SELECT Id, X100_With_ROI__c, Building__c,
                                (SELECT Id, Milestone_Event__c, Installment__c, Percent__c, Due_Type__c, 
                                 Payment_Milestone__c, Payment_Milestone__r.Milestone_Event__c, Date__c
                                 FROM Payment_Schedules__r
                                 ORDER BY CreatedDate ASC)
                                FROM Payment_Plan__c 
                                WHERE DP_Plan__c = true 
                                AND Approval_Step_Status__c LIKE '%Approved%' AND StatusField__c = 'Active' 
                                AND Building__c IN :buildingIds 
                                ORDER BY CreatedDate ASC ]) {
            buildingIdToPaymentPlan.put(pp.Building__c, pp);
        }
        
        // Create Selected Payment Plans
        List<Selected_Payment_Plan__c> selectedPPList = new List<Selected_Payment_Plan__c>();
        Map<Id, Id> cuIdToSelectedPPId = new Map<Id, Id>();
        
        for(Customer_Unit__c cu : customerUnits) {
            Id buildingId = cuIdToBuildingId.get(cu.Id);
            Payment_Plan__c pp = buildingIdToPaymentPlan.get(buildingId);
            
            if(pp == null) continue; // Skip if payment plan not found
            
            Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
                Sales_Booking__c = cuIdToSalesBookingId.get(cu.Id),
                Customer_Unit__c = cu.Id,
                Payment_Plan__c = pp.Id,
                Is_Active__c = false,
                Version__c = 0,
                Plan_With_ROI__c = pp.X100_With_ROI__c
            );
            selectedPPList.add(spp);
        }
        
        if(!selectedPPList.isEmpty()) {
            insert selectedPPList;
            
            // Map customer unit ID to selected payment plan ID
            for(Selected_Payment_Plan__c spp : selectedPPList) {
                cuIdToSelectedPPId.put(spp.Customer_Unit__c, spp.Id);
            }
            
            // Create all Payment Line Items and Aggregated Payment Line Items
            List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();
            List<Aggregated_Payment_Line_Item__c> aggregatedLineItems = new List<Aggregated_Payment_Line_Item__c>();
            
            // Map to track aggregated line items by booking ID and installment
            Map<String, Aggregated_Payment_Line_Item__c> bookingInstallmentToAggItem = new Map<String, Aggregated_Payment_Line_Item__c>();
            
            // Current date for calculations
            DateTime currentDateTime = System.now();
            Date currentDate = System.today();
            
            // Process each customer unit
            for(Customer_Unit__c cu : customerUnits) {
                Id buildingId = cuIdToBuildingId.get(cu.Id);
                Payment_Plan__c pp = buildingIdToPaymentPlan.get(buildingId);
                Id selectedPPId = cuIdToSelectedPPId.get(cu.Id);
                Id salesBookingId = cuIdToSalesBookingId.get(cu.Id);
                Decimal sellingPrice = cuIdToSellingPrice.get(cu.Id);
                
                if(pp == null || selectedPPId == null) continue;
                
                // Track last payment date for sequential calculations
                Date lastPaymentDate = null;
                
                // Process payment schedules
                for(Payment_Schedule__c schedule : pp.Payment_Schedules__r) {
                    // Create a key for tracking aggregated items
                    String bookingInstallmentKey = salesBookingId + '-' + schedule.Installment__c;
                    
                    // Check if we already created an aggregated line item for this booking & installment
                    if(!bookingInstallmentToAggItem.containsKey(bookingInstallmentKey)) {
                        // Calculate payment date based on milestone
                        Date paymentDate = null;
                        
                        if(schedule.Date__c != null) {
                            paymentDate = schedule.Date__c;
                        } else if(milestoneIdToMilestoneName.containsKey(schedule.Payment_Milestone__c)) {
                            String milestoneName = milestoneIdToMilestoneName.get(schedule.Payment_Milestone__c);
                            
                            if(milestoneName.containsIgnoreCase('Immediate')) {
                                paymentDate = currentDate;
                            } 
                            else if(milestoneName.containsIgnoreCase('Due On')) {
                                if(lastPaymentDate == null) {
                                    paymentDate = currentDate.addMonths(1);
                                } else {
                                    paymentDate = lastPaymentDate.addMonths(1);
                                }
                            }
                            else if(milestoneName.containsIgnoreCase('BOOKING DATE')) {
                                String eventType = milestoneIdToEventType.get(schedule.Payment_Milestone__c);
                                
                                if(eventType.containsIgnoreCase('Months') && 
                                   milestoneIdToMilestoneMonths.containsKey(schedule.Payment_Milestone__c)) {
                                    Decimal months = milestoneIdToMilestoneMonths.get(schedule.Payment_Milestone__c);
                                    paymentDate = currentDateTime.addMonths(Integer.valueOf(months)).date();
                                } 
                                else if(eventType.containsIgnoreCase('Days') && 
                                       milestoneIdToMilestoneDays.containsKey(schedule.Payment_Milestone__c)) {
                                    Decimal days = milestoneIdToMilestoneDays.get(schedule.Payment_Milestone__c);
                                    paymentDate = currentDateTime.addDays(Integer.valueOf(days)).date();
                                }
                            }
                        }
                        
                        lastPaymentDate = paymentDate;
                        
                        // Create Aggregated Payment Line Item
                        Aggregated_Payment_Line_Item__c aggLineItem = new Aggregated_Payment_Line_Item__c(
                            Sales_Booking__c = salesBookingId,
                            Installment__c = schedule.Installment__c,
                            Percent__c = schedule.Percent__c,
                            Payment_Milestone__c = schedule.Payment_Milestone__c,
                            Due_Type__c = schedule.Due_Type__c,
                            Payment_Date__c = paymentDate,
                            Version__c = 1,
                            Is_Active__c = true
                        );
                        
                        aggregatedLineItems.add(aggLineItem);
                        bookingInstallmentToAggItem.put(bookingInstallmentKey, aggLineItem);
                    }
                    
                    // Create Payment Line Item
                    Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
                        Selected_Payment_Plan__c = selectedPPId,
                        Installment__c = schedule.Installment__c,
                        Milestone__c = schedule.Payment_Milestone__c,
                        Percent__c = schedule.Percent__c,
                        Due_Type__c = schedule.Due_Type__c,
                        Due_Amount_Number__c = (sellingPrice * schedule.Percent__c / 100)
                    );
                    
                    paymentLineItems.add(lineItem);
                }
            }
            
            // Insert aggregated line items
            if(!aggregatedLineItems.isEmpty()) {
                insert aggregatedLineItems;
                
                // Map to store the Id of inserted aggregated line items
                Map<String, Id> bookingInstallmentToAggItemId = new Map<String, Id>();
                Map<Id, Date> aggItemIdToPaymentDate = new Map<Id, Date>();
                
                for(Aggregated_Payment_Line_Item__c ali : aggregatedLineItems) {
                    String key = ali.Sales_Booking__c + '-' + ali.Installment__c;
                    bookingInstallmentToAggItemId.put(key, ali.Id);
                    aggItemIdToPaymentDate.put(ali.Id, ali.Payment_Date__c);
                }
                
                // Update payment line items with aggregated line item IDs and payment dates
                for(Payment_Line_Item__c pli : paymentLineItems) {
                    // Get the selected payment plan to find the booking ID
                    Id selectedPPId = pli.Selected_Payment_Plan__c;
                    
                    // Find the relevant customer unit to get the sales booking ID
                    for(Customer_Unit__c cu : customerUnits) {
                        if(cuIdToSelectedPPId.get(cu.Id) == selectedPPId) {
                            Id salesBookingId = cuIdToSalesBookingId.get(cu.Id);
                            String key = salesBookingId + '-' + pli.Installment__c;
                            
                            if(bookingInstallmentToAggItemId.containsKey(key)) {
                                Id aggItemId = bookingInstallmentToAggItemId.get(key);
                                pli.Aggregated_Payment_Line_Item__c = aggItemId;
                                pli.Payment_Date__c = aggItemIdToPaymentDate.get(aggItemId);
                            }
                            
                            break;
                        }
                    }
                }
            }
            
            // Insert payment line items
            if(!paymentLineItems.isEmpty()) {
                insert paymentLineItems;
            }
        }
    }
}