public class customerUnitTriggerHandler implements TriggerDispatcherInterface.DispatcherHandler {

    public static Boolean isRunning = false;  //Added by vikas 10/04

    // ---------------- Dispatacher routing (cast & delegate only) ----------------
    public void executeBeforeInsertTrigger(List<SObject> newList) {
        beforeInsert((List<Customer_Unit__c>) newList);
    }

    public void executeAfterInsertTrigger(List<SObject> newList, Map<Id,SObject> newMap) {}

    public void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id,SObject> newMap, Map<Id,SObject> oldMap) {
        beforeUpdate((List<Customer_Unit__c>) newList, (Map<Id, Customer_Unit__c>) oldMap);
    }

    public void executeAfterUpdateTrigger(List<SObject> newList, Map<Id,SObject> newMap, Map<Id,SObject> oldMap) {
        afterUpdate((List<Customer_Unit__c>) newList, (Map<Id, Customer_Unit__c>) oldMap);
    }

    public void executeBeforeDeleteTrigger(Map<Id,SObject> oldMap) {}

    public void executeAfterDeleteTrigger(Map<Id,SObject> oldMap) {}

    // ---------------- Business logic ----------------
    public static void afterUpdate(List<Customer_Unit__c> newUnits, Map<Id, Customer_Unit__c> oldUnits) {
        if(isRunning) return;
        isRunning = true;
        List<Customer_Unit__c> spaExecutedUnits = new List<Customer_Unit__c>();
        list<Customer_Unit_Other_Charges__c> otherChargesList = new list<Customer_Unit_Other_Charges__c>(); //Added by vikas 10/04
        List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>(); //Added by vikas 10/04
        Set<Id> unitIds = new Set<Id>();
        
        List<String> chargeNamesToCreate = new List<String>{'Notary Invoice', 'DLD Term Invoice'};
        List<Other_charges_Invoice_Amount__mdt> otherChargesMDT = [SELECT Charges_Name__c, Amount__c, VAT_Rate__c, Immediate_Immediate_Registration_fees__c FROM Other_charges_Invoice_Amount__mdt WHERE Charges_Name__c IN :chargeNamesToCreate];

        List<CreateInvoiceController.OtherChargeWrapper> notaryInvoicesToCreate = new List<CreateInvoiceController.OtherChargeWrapper>();
        for (Customer_unit__c unit : newUnits) {
            if (oldUnits.get(unit.Id).SPA_Execution_Date__c == null && unit.SPA_Execution_Date__c != null && 
                (unit.SPA_Execution_Date__c != oldUnits.get(unit.Id).SPA_Execution_Date__c)) {
                    spaExecutedUnits.add(unit);
                }
            if (oldUnits.get(unit.Id).Termination_Active__c != unit.Termination_Active__c 
                && unit.Termination_Active__c
                && (oldUnits.get(unit.Id).Termination_other_charges__c == false 
                    || oldUnits.get(unit.Id).Termination_other_charges__c == null)){  //Added by vikas 10/04
                 unitIds.add(unit.Id);
            }
            if (oldUnits.get(unit.Id).Notary_Notice_Sent__c == false && unit.Notary_Notice_Sent__c == true) {
                CreateInvoiceController.OtherChargeWrapper ocWrapper = new CreateInvoiceController.OtherChargeWrapper();
                ocWrapper.customerUnitId = unit.Id;
                ocWrapper.chargeType = 'Notary Invoice';
                ocWrapper.category = 'Actual';
                ocWrapper.description = 'Notary Invoice';
                notaryInvoicesToCreate.add(ocWrapper);
            }
        }
        
        Map<Id, Set<String>> existingChargesByUnit = new Map<Id, Set<String>>();
        if(unitIds.size() > 0) {
            for (Customer_Unit_Other_Charges__c charge : [SELECT Customer_Unit__c, Charges_Name__c FROM Customer_Unit_Other_Charges__c 
                                                          WHERE Customer_Unit__c IN :unitIds AND Charges_Name__c IN ('Notary Invoice', 'DLD Term Invoice')]) {
                if (!existingChargesByUnit.containsKey(charge.Customer_Unit__c)) {
                    existingChargesByUnit.put(charge.Customer_Unit__c, new Set<String>());
                }
            
                existingChargesByUnit.get(charge.Customer_Unit__c).add(charge.Charges_Name__c);
            }
        }
        
        Map<Id, Customer_Unit__c> newUnitsMap = new Map<Id, Customer_Unit__c>(newUnits);
        for (Id unitId : unitIds) {
            Customer_Unit__c unit = newUnitsMap.get(unitId);
            Set<String> existingChargeNames = existingChargesByUnit.get(unitId);
            
            for (Other_charges_Invoice_Amount__mdt mdt : otherChargesMDT) {
                if (existingChargeNames != null && existingChargeNames.contains(mdt.Charges_Name__c)) {
                    continue;
                }
                        
                    Customer_Unit_Other_Charges__c oc = new Customer_Unit_Other_Charges__c();
                    oc.Charges_Name__c = mdt.Charges_Name__c;              
                    oc.Amount__c = mdt.Amount__c;
                oc.Customer_Unit__c = unitId;
                    oc.VAT_Rate__c = mdt.VAT_Rate__c;
                    oc.Type__c = 'Amount';
                    oc.Sales_Booking__c = unit.Sales_Booking__c;
                    
                if (mdt.Immediate_Immediate_Registration_fees__c != null) {
                    oc.Immediate_Registration_fees__c = mdt.Immediate_Immediate_Registration_fees__c;
                }
                    otherChargesList.add(oc);
                }
            unitsToUpdate.add(new Customer_Unit__c(Id = unit.Id, Termination_other_charges__c = true));
        }
                
        if(!otherChargesList.isEmpty()){
            insert otherChargesList;
        }
        if(!unitsToUpdate.isEmpty()){
            update unitsToUpdate;
        }
        
        if(!notaryInvoicesToCreate.isEmpty()){
            CreateInvoiceController.invoiceCreationForOtherCharges(notaryInvoicesToCreate);
        }
        
        updatePdcReceivedOnBooking(newUnits, oldUnits);
        createCommissionDetailRecord(newUnits, oldUnits);
    }

    public static void beforeUpdate(List<Customer_Unit__c> newUnits, Map<Id, Customer_Unit__c> oldUnits) {
        List<Customer_Unit__c> dpRelevantUnits = new List<Customer_Unit__c>();
        for (Customer_unit__c unit : newUnits) {
           if(unit.Selling_Price_In_AED__c != null && unit.Selling_Price_In_AED__c != oldUnits.get(unit.Id).Selling_Price_In_AED__c) {
			unit.Selling_price_in_words__c = AmountToWordsConverter.convertAmountToWords(unit.Selling_Price_In_AED__c);
		   }
           Customer_Unit__c old = oldUnits.get(unit.Id);
           if (unit.DP_Paid_Amount__c != old.DP_Paid_Amount__c
               || unit.Down_payment_amount__c != old.Down_payment_amount__c
               || unit.Paid_Percentage__c != old.Paid_Percentage__c
               || unit.Realise_Collection__c != old.Realise_Collection__c
               || unit.Registration_Fees_Paid__c != old.Registration_Fees_Paid__c
               || unit.Administration_Fees_Paid__c != old.Administration_Fees_Paid__c
               || unit.Sales_Booking__c != old.Sales_Booking__c) {
               dpRelevantUnits.add(unit);
           }
        }

        if (!dpRelevantUnits.isEmpty()) {
            calculateDpConditions(dpRelevantUnits);
        }
    }

    public static void beforeInsert(List<Customer_Unit__c> records) {
        for (Customer_Unit__c cUnit : records) {
            if (cUnit.Selling_Price_Number__c != null) {
                cUnit.Selling_Price_Number__c = cUnit.Selling_Price_Number__c.setScale(2);
            }
			if (cUnit.Selling_Price_In_AED__c != null) {
				cUnit.Selling_price_in_words__c = AmountToWordsConverter.convertAmountToWords(cUnit.Selling_Price_In_AED__c);
        	}
    	}
    }


    public static void calculateDpConditions(List<Customer_Unit__c> newUnits) {
        Set<Id> bookingIds = new Set<Id>();
        for (Customer_Unit__c c : newUnits) {
            if (c.Sales_Booking__c != null) {
                bookingIds.add(c.Sales_Booking__c);
            }
        }
        
        Map<Id, Sales_Booking__c> bookingMap = new Map<Id, Sales_Booking__c>();
        if (!bookingIds.isEmpty()) {
            bookingMap = new Map<Id, Sales_Booking__c>([
                SELECT Id, DP_Split_Percentage__c 
                FROM Sales_Booking__c 
                WHERE Id IN :bookingIds
            ]);
        }
        
        for (Customer_Unit__c c : newUnits) {
            Decimal paidDp = c.DP_Paid_Amount__c == null ? 0 : c.DP_Paid_Amount__c;
            Decimal totalDp = c.Down_payment_amount__c;
    
            if (totalDp == null || totalDp == 0) continue;
    
            Decimal pct = (paidDp / totalDp) * 100;
            c.DP_Paid__c = pct >= 100;
            
            // New Requirement Logic for DP OK
            Decimal actualDpPct = 0;
            if (c.Sales_Booking__c != null && bookingMap.containsKey(c.Sales_Booking__c)) {
                actualDpPct = bookingMap.get(c.Sales_Booking__c).DP_Split_Percentage__c == null ? 0 : bookingMap.get(c.Sales_Booking__c).DP_Split_Percentage__c;
            }
            
            Decimal paidPct = c.Paid_Percentage__c == null ? 0 : c.Paid_Percentage__c;
            Decimal realizedCollection = c.Realise_Collection__c == null ? 0 : c.Realise_Collection__c;
            
            Boolean isDpThresholdMet = false;
            
            if (actualDpPct <= 2) {
                // Exceptional Condition: Actual DP% <= 2%, DP OK when Paid Percentage >= 10%
                isDpThresholdMet = paidPct >= 10;
            } else {
                // Normal Condition: Paid% OR Realized Collection >= 95% of Actual DP%
                Boolean isPaidPctMet = paidPct >= (0.95 * actualDpPct);
                Boolean isRealizedMet = totalDp > 0 && realizedCollection >= (0.95 * totalDp);
                isDpThresholdMet = isPaidPctMet || isRealizedMet;
            }
            
            Boolean isOqoodPaid = c.Registration_Fees_Paid__c == true;
            Boolean isAdminPaid = c.Administration_Fees_Paid__c == true;
            
            c.DP_OK__c = isOqoodPaid && isAdminPaid && isDpThresholdMet;
        }
    }
    // Fires after DP OK is calculated. Updates PDC_Received__c on the parent Sales Booking.
    private static void updatePdcReceivedOnBooking(List<Customer_Unit__c> newUnits, Map<Id, Customer_Unit__c> oldUnits) {
        Set<Id> bookingIds = new Set<Id>();
        Set<Id> customerUnitIds = new Set<Id>();
        for (Customer_Unit__c cu : newUnits) {
            Customer_Unit__c oldCu = oldUnits != null ? oldUnits.get(cu.Id) : null;
            if (cu.Sales_Booking__c != null && oldCu != null && (
                cu.DP_OK__c != oldCu.DP_OK__c ||
                cu.Realise_Collection__c != oldCu.Realise_Collection__c ||
                cu.Un_Realized_Collection_PDCs__c != oldCu.Un_Realized_Collection_PDCs__c ||
                cu.TotalCollectableAmount__c != oldCu.TotalCollectableAmount__c
            )) {
                bookingIds.add(cu.Sales_Booking__c);
                customerUnitIds.add(cu.Id);
            }
        }
        
        if (bookingIds.isEmpty()) return;
        
        Map<Id, Sales_Booking__c> bookingMap = new Map<Id, Sales_Booking__c>([
            SELECT Id, PDC_Received__c 
            FROM Sales_Booking__c 
            WHERE Id IN :bookingIds
        ]);
        
        Map<Id, Selected_Payment_Plan__c> activePlanMap = new Map<Id, Selected_Payment_Plan__c>();
        if (!customerUnitIds.isEmpty()) {
            List<Selected_Payment_Plan__c> activePlansList = [
                SELECT Id, Customer_Unit__c, Is_PDC_Type__c 
                FROM Selected_Payment_Plan__c 
                WHERE Customer_Unit__c IN :customerUnitIds AND Is_Active__c = true
            ];
            
            if (activePlansList != null && !activePlansList.isEmpty()) {
                for (Selected_Payment_Plan__c spp : activePlansList) {
                    activePlanMap.put(spp.Customer_Unit__c, spp);
                }
            }
        }
        
        List<Sales_Booking__c> bookingsToUpdate = new List<Sales_Booking__c>();
        
        for (Customer_Unit__c cu : newUnits) {
            if (cu.Sales_Booking__c == null || !bookingIds.contains(cu.Sales_Booking__c)) continue;
            
            Decimal realisedCollection = cu.Realise_Collection__c != null ? cu.Realise_Collection__c : 0;
            Decimal unRealizedPDCs = cu.Un_Realized_Collection_PDCs__c != null ? cu.Un_Realized_Collection_PDCs__c : 0;
            
            Decimal totalCollectibleAmmount = cu.TotalCollectableAmount__c != null ? cu.TotalCollectableAmount__c : 0; 
            Selected_Payment_Plan__c activePlan = activePlanMap.get(cu.Id);
            Boolean isPdcPlan = false;
            if (activePlan != null && activePlan.Is_PDC_Type__c == 'Yes') {
                isPdcPlan = true;
            }
            
            Boolean isPdcReceived = false;
            if (cu.DP_OK__c == true && isPdcPlan && ((realisedCollection + unRealizedPDCs) >= totalCollectibleAmmount)) {
                isPdcReceived = true;
            }
            
            Sales_Booking__c booking = bookingMap.get(cu.Sales_Booking__c);
            if (booking != null && booking.PDC_Received__c != isPdcReceived) {
                booking.PDC_Received__c = isPdcReceived;
                bookingsToUpdate.add(booking);
            }
        }
        
        if (!bookingsToUpdate.isEmpty()) {
            update bookingsToUpdate;
        }
    }

    public static List<Commission_Detail__c> createCommissionDetailRecord(List<Customer_Unit__c> newList, Map<Id, Customer_Unit__c> oldMap) {    
        List<Commission_Detail__c> commissionDetailListToInsert = new List<Commission_Detail__c>();
        List<Id> eligibleCUIds = new List<Id>();
        
        for (Customer_Unit__c cu : newList) {
            if (isEligibleForCDCreation(cu)
                	&& (
                        	(cu.Create_CD__c && cu.Create_CD__c != oldMap.get(cu.Id).Create_CD__c) ||
                        	oldMap == null ||
                        	(cu.Unit_Active__c != oldMap.get(cu.Id).Unit_Active__c || cu.Admin_Fee_Paid__c != oldMap.get(cu.Id).Admin_Fee_Paid__c 
                                    || cu.Registration_Fees_Paid__c != oldMap.get(cu.Id).Registration_Fees_Paid__c || cu.DP_OK__c != oldMap.get(cu.Id).DP_OK__c
                                    || cu.DP__c != oldMap.get(cu.Id).DP__c || cu.Selling_Price_Inclusive_VAT__c != oldMap.get(cu.Id).Selling_Price_Inclusive_VAT__c
                                    || cu.Realise_Collection__c != oldMap.get(cu.Id).Realise_Collection__c
                            	) 
                    	)
           ) {
                   eligibleCUIds.add(cu.Id);
        	}
        }
        
        if (eligibleCUIds.isEmpty()) {
            return null;
        }
        
        List<Customer_Unit__c> fetchedCustomerUnits = getCustomerUnitListByIds(eligibleCUIds);
    
        for(Customer_Unit__c cu: fetchedCustomerUnits) {
            if(cu.Commission_Details__r.size() > 0) {
                continue;
                
            } else {
                commissionDetailListToInsert.add(buildCommissionDetailRecord(cu));
            }
        }
        
        if (!commissionDetailListToInsert.isEmpty()) {
            insert commissionDetailListToInsert;
        }
        return commissionDetailListToInsert;
    }
    
    public static Boolean isEligibleForCDCreation(Customer_Unit__c cu) {
        Boolean isEligibleDP = false;
        Decimal minDPPercent = cu.PDC_Deal__c ? Decimal.valueOf(Label.DP_for_Commission_Min_PDC) : Decimal.valueOf(Label.DP_for_Commission_Min);
        
        if(cu.Selling_Price_Inclusive_VAT__c != null && cu.Selling_Price_Inclusive_VAT__c > 0 && cu.Realise_Collection__c != null 
           		&& ((cu.Realise_Collection__c/cu.Selling_Price_Inclusive_VAT__c)*100 > minDPPercent)) {
			isEligibleDP = true;
		}
        return cu.Unit_Active__c == 'Yes' && cu.Admin_Fee_Paid__c && cu.Registration_Fees_Paid__c && cu.DP_OK__c && isEligibleDP; /*cu.DP__c > Decimal.valueOf(Label.DP_for_Commission_Min*/
    }
    
    public static Commission_Detail__c buildCommissionDetailRecord(Customer_Unit__c cu) {
        Map<String, String> dealTypeMap = new Map<String, String>{
            'Indirect Sale' => 'Indirect Sales',
            'Direct Sale'   => 'Direct Sales',
            'Broker Sale'   => 'Broker\'s Sale'
        };
            
        Commission_Detail__c cd = new Commission_Detail__c(
                    RecordTypeId = Schema.SObjectType.Commission_Detail__c.getRecordTypeInfosByDeveloperName().get('Internal_Commission').getRecordTypeId(),
                    Approval_Status__c = 'New',
                    Commission_Category__c = 'Internal Commission',
                    Customer_Unit__c = cu.Id,
                    Sales_Booking__c = cu.Sales_Booking__c,
                    Payment_Status__c = 'Unpaid',
                    Status__c = 'Proforma',
                    Submit_for_Approval__c = true,
            		Commission_Release_Percent__c = 100,
            		Commission_Sales_Value__c = cu.Selling_Price_Inclusive_VAT__c,
            		Down_Payment_Amount__c = cu.Down_payment_amount__c,
            		Realised_Collection__c = cu.Realise_Collection__c
                );
        if(cu.Sales_Booking__c != null) {
            Decimal sellingPrice = (cu.Sales_Booking__r.Exceptional_Commission_Pricing__c != null && cu.Sales_Booking__r.Exceptional_Commission_Pricing__c < cu.Selling_Price_Number__c) 
                                    ? cu.Sales_Booking__r.Exceptional_Commission_Pricing__c : cu.Selling_Price_Number__c;
            
            cd.Type__c = dealTypeMap.containsKey(cu.Sales_Booking__r.Deal_Type__c) ? dealTypeMap.get(cu.Sales_Booking__r.Deal_Type__c) : 'Direct Sales';
            cd.Selling_Price__c = sellingPrice;
            cd.Prop_Consultant__c = cu.Sales_Booking__r.Sales_Executive_1__c;
            cd.Property_Consultant_2__c = cu.Sales_Booking__r.Sales_Executive_2__c;
            cd.Property_Consultant_3__c = cu.Sales_Booking__r.Sales_Executive_3__c;
            cd.Chief_Sales_Officer__c = cu.Sales_Booking__r.Chief_Sales_Officer__c;
            cd.Sales_Director_User__c = cu.Sales_Booking__r.Sales_Manager__c;
            cd.Sales_Director_2__c = cu.Sales_Booking__r.Sales_Manager_2__c;        
            cd.Sales_Director_3__c = cu.Sales_Booking__r.Sales_Manager_3__c;
            cd.Sales_VP__c = cu.Sales_Booking__r.Head_of_Sales__c;
            cd.VP_of_Sales_2__c = cu.Sales_Booking__r.Head_of_Sales_2__c;
            cd.Sales_VP_3__c =  cu.Sales_Booking__r.Head_of_Sales_3__c;
            cd.PV_Agent_User__c = cu.Sales_Booking__r.Lead__c != null ? cu.Sales_Booking__r.Lead__r.Initiated_By_PV__c : null;
            cd.PVA_Manager_User__c = cu.Sales_Booking__r.Lead__c != null && cu.Sales_Booking__r.Lead__r.Initiated_By_PV__c != null ? cu.Sales_Booking__r.Lead__r.Initiated_By_PV__r.ManagerId : null;
			cd.PV_HOD_User__c = (cu.Sales_Booking__r.Lead__c != null && cu.Sales_Booking__r.Lead__r.Initiated_By_PV__c != null && cu.Sales_Booking__r.Lead__r.Initiated_By_PV__r.ManagerId != null) ? cu.Sales_Booking__r.Lead__r.Initiated_By_PV__r.Manager.ManagerId : null;
            cd.TS_Agent_User__c = cu.Sales_Booking__r.Lead__c != null ? cu.Sales_Booking__r.Lead__r.TeleSales_Lead_Agent__c : null;
            cd.TSA_Manager_User__c = cu.Sales_Booking__r.Lead__c != null && cu.Sales_Booking__r.Lead__r.TeleSales_Lead_Agent__c != null ? cu.Sales_Booking__r.Lead__r.TeleSales_Lead_Agent__r.ManagerId : null;
        }
        return cd;
    }
        
    public static List<Customer_Unit__c> getCustomerUnitListByIds(List<Id> cuIdList) {
        if(!cuIdList.isEmpty()) {
            Id internalRTID = Schema.SObjectType.Commission_Detail__c.getRecordTypeInfosByDeveloperName().get('Internal_Commission').getRecordTypeId();
            return [SELECT 
                        Id, 
                    	Down_payment_amount__c,
                    	Realise_Collection__c,
                    	Selling_Price_Number__c,
                    	Selling_Price_Inclusive_VAT__c,
                        Sales_Booking__c,
                    	Sales_Booking__r.Deal_Type__c,
                        Sales_Booking__r.Exceptional_Commission_Pricing__c,
                    	Sales_Booking__r.Lead__c,
                    	Sales_Booking__r.Lead__r.Initiated_By_PV__c,
                    	Sales_Booking__r.Lead__r.Initiated_By_PV__r.ManagerId,
                    	Sales_Booking__r.Lead__r.Initiated_By_PV__r.Manager.ManagerId,
                    	Sales_Booking__r.Lead__r.TeleSales_Lead_Agent__c,
                    	Sales_Booking__r.Lead__r.TeleSales_Lead_Agent__r.ManagerId,
                        Sales_Booking__r.Sales_Executive_1__c,
                        Sales_Booking__r.Sales_Executive_2__c,
                        Sales_Booking__r.Sales_Executive_3__c,
                        Sales_Booking__r.Chief_Sales_Officer__c,
                        Sales_Booking__r.Sales_Manager__c,
                        Sales_Booking__r.Sales_Manager_2__c,
                        Sales_Booking__r.Sales_Manager_3__c,
                        Sales_Booking__r.Head_of_Sales__c,
                        Sales_Booking__r.Head_of_Sales_2__c,
                        Sales_Booking__r.Head_of_Sales_3__c,
                        (SELECT Id FROM Commission_Details__r WHERE Status__c NOT IN ('Rejected', 'Invoice Rejected') AND RecordTypeId =:internalRTID) 
                    FROM Customer_Unit__c WHERE Id IN:cuIdList];
        } 
        return null;
    }
    
    @InvocableMethod
    public static List<Commission_Detail__c> createCommissionDetailByCustomerUnit(List<Requests> req) {
        List<Id> cuIds = new List<Id>();
    
        for (Requests r : req) {
            if (r.cu != null && r.cu.Id != null && isEligibleForCDCreation(r.cu)) {
                cuIds.add(r.cu.Id);
            }
        }
    
        if (cuIds.isEmpty()) {
            return new List<Commission_Detail__c>();
        }
    
        List<Customer_Unit__c> fetchedCustomerUnits = getCustomerUnitListByIds(cuIds);
        List<Commission_Detail__c> commissionDetailList = new List<Commission_Detail__c>();
    
        for (Customer_Unit__c cu : fetchedCustomerUnits) {
            if (cu.Commission_Details__r.isEmpty()) {
                commissionDetailList.add(buildCommissionDetailRecord(cu));
            }
        }
    
        if (!commissionDetailList.isEmpty()) {
            insert commissionDetailList;
        }
    
        return commissionDetailList;
    }
    
    public class Requests {
        @InvocableVariable(required=true)
        public Customer_Unit__c cu;
    }

}