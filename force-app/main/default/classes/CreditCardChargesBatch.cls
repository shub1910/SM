public class CreditCardChargesBatch implements Database.Batchable<SObject>, Schedulable {

    private static final Integer INDIRECT_EXEMPT_DAYS   = Integer.valueOf(AppSetting__mdt.getInstance('IndirectCreditCardDays').TextValue__c);
    private static final Integer DIRECT_EXEMPT_DAYS     = Integer.valueOf(AppSetting__mdt.getInstance('DirectCreditCardDays').TextValue__c);
    private static final Decimal EXEMPTION_PERCENTAGE   = Decimal.valueOf(AppSetting__mdt.getInstance('CapExemptionPercentage').TextValue__c);
    private static final Decimal ONE_TIME_EXEMPTION_50K = Decimal.valueOf(AppSetting__mdt.getInstance('OneTimeExemptionAmtCC').TextValue__c);
    private static Date ccPolicyDate = Date.valueOf(AppSetting__mdt.getInstance('CCAutoChargesPolicyDate').TextValue__c);
    private static final List<String> CC_PAYMENT_MODE_LIST         = (AppSetting__mdt.getInstance('CCModeOfPayment').Long_Text_Area_Value__c).split(',');
    private static final Decimal serviceChargePercent = Decimal.valueOf(AppSetting__mdt.getInstance('Service_charge_percent').TextValue__c);
    
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new CreditCardChargesBatch(), 5);
    }
    
    private Set<Id> specificUnitIds;

    // Default constructor — runs for all units
    public CreditCardChargesBatch() {
        this.specificUnitIds = null;
    }

    // Constructor with specific IDs
    public CreditCardChargesBatch(Set<Id> unitIds) {
        this.specificUnitIds = (unitIds != null && !unitIds.isEmpty()) ? unitIds : null;
    }
    
    public Database.QueryLocator start(Database.BatchableContext bc) {
        String baseQuery =
        'SELECT ' +
        '    Id, Name, ' +
        '    Sales_Booking__r.Deal_Type__c, ' +
        '    Sales_Booking__r.Deal_Submission_Date__c, ' +
        '    Selling_Price_Inclusive_VAT__c, ' +
        '    Admin_Fee__c, ' +
        '    Selling_Price_Number__c, ' +
        '    Registration_Fees_Number__c, ' +
        '    CC_Total_Exempted_Amount__c, ' +
        '    Availed_CC_Exemption__c, ' +
        '    ( ' +
        '        SELECT ' +
        '            Id, Name, Customer_Unit__c, Value_Date__c, ' +
        '            Receipt_Amount_Project_Currency__c, Receipt_Date__c, ' +
        '            GL_Date_Unidentified__c, Processed_For_Credit_Card__c, ' +
        '            Mode_Of_Payment__c, Oracle_Receipt_Status__c, ' +
        '            Sales_Booking__c, Unidentified__c ' +
        '        FROM Receipts__r ' +
        '        WHERE Mode_Of_Payment__c IN :CC_PAYMENT_MODE_LIST ' +
        '          AND Receipt_Amount_Project_Currency__c > 0 ' +
        '          AND Is_Receipt_Reversed__c = false ' +
        '          AND Oracle_Receipt_Status__c = \'CLEARED\' ' +
        '          AND Sales_Booking__c != null ' +
        '          AND Unidentified__c = false ' +
        '        ORDER BY Value_Date__c ASC ' +
        '    ) ' +
        'FROM Customer_Unit__c ' +
        'WHERE Unit_Active__c = \'Yes\' ' +
        '  AND Sales_Booking__r.Deal_Submission_Date__c != null ' +
        '  AND Sales_Booking__c != null ' +
        '  AND Sales_Booking__r.Deal_Submission_Date__c >= :ccPolicyDate ' +
        '  AND Id IN ( ' +
        '        SELECT Customer_Unit__c FROM Receipt__c ' +
        '        WHERE Mode_Of_Payment__c IN :CC_PAYMENT_MODE_LIST ' +
        '          AND Receipt_Amount_Project_Currency__c > 0 ' +
        '          AND Oracle_Receipt_Status__c = \'CLEARED\' ' +
        '          AND Sales_Booking__c != null ' +
        '          AND Is_Receipt_Reversed__c = false ' +
        '          AND Unidentified__c = false ' +
        '  ) ' +
        (specificUnitIds != null && !specificUnitIds.isEmpty() ? ' AND Id IN :specificUnitIds ' : '');

        return Database.getQueryLocator(baseQuery);
    }

    public void execute(Database.BatchableContext bc, List<Customer_Unit__c> customerUnits) {
       Savepoint sp = Database.setSavepoint();
       try {
            Constants.batchName = 'CreditCardChargesBatch';
            if (customerUnits == null || customerUnits.isEmpty()) {
                return;
            }
    
            Map<Id, Decimal> unitExemptedMap = new Map<Id, Decimal>();
            Map<Id, Boolean> unitCCAvailedMap = new Map<Id, Boolean>();
    
            List<Receipt__c> receiptsToUpdate = new List<Receipt__c>();
            Map<Id, Decimal> unitCapUpdates = new Map<Id, Decimal>();
            Map<Id, Boolean> unitCCFlagUpdates = new Map<Id, Boolean>();
            List<CreateInvoiceController.ReceiptChargesWrapper> validReceiptForInvCreationList =
                new List<CreateInvoiceController.ReceiptChargesWrapper>();
    
            for (Customer_Unit__c cu : customerUnits) {
                unitCCAvailedMap.put(cu.Id, cu.Availed_CC_Exemption__c == true);
            }
    
            for (Customer_Unit__c cu : customerUnits) {
                if (cu.Receipts__r == null || cu.Receipts__r.isEmpty()) {
                    continue;
                }
    
                Date reservationDate = cu.Sales_Booking__r.Deal_Submission_Date__c;
                if (reservationDate == null) {
                    continue;
                }
    
                String dealType = cu.Sales_Booking__r.Deal_Type__c;
                Integer maxDays = (dealType == 'Direct Sale') ? DIRECT_EXEMPT_DAYS : INDIRECT_EXEMPT_DAYS;
                Decimal propertyValue = cu.Selling_Price_Number__c != null
                    ? cu.Selling_Price_Number__c 
                    : 0;
                Decimal exemptionCap = (propertyValue * EXEMPTION_PERCENTAGE);
                Decimal cumulativeExempted = 0;
                
                //Process all receipts first to derive the data
                for (Receipt__c receipt : cu.Receipts__r) {
                    if (receipt.Processed_For_Credit_Card__c == false) {
                        continue;
                    }

                    Decimal transactionAmt = receipt.Receipt_Amount_Project_Currency__c;
                    if (transactionAmt == null || transactionAmt <= 0) {
                        continue;
                    }

                    Date comparisonDate = receipt.Value_Date__c;
                    if (comparisonDate == null) {
                        continue;
                    }

                    Integer daysDiff = reservationDate.daysBetween(comparisonDate);
                    Boolean withinWindow = (daysDiff <= maxDays);

                    if (withinWindow) {
                        Decimal remainingCap = exemptionCap - cumulativeExempted;
                        if (remainingCap < 0) {
                            remainingCap = 0;
                        }
                        if (remainingCap == 0) {
                            //Fully chargeble
                        } else if (transactionAmt <= remainingCap) {
                            cumulativeExempted += transactionAmt;
                        } else {
                            cumulativeExempted += remainingCap;
                        }
                    }
                    unitCapUpdates.put(cu.Id, cumulativeExempted);
                    unitExemptedMap.put(cu.Id, cumulativeExempted);
                }
                
                //Process the unprocessed receipts only
                for (Receipt__c receipt : cu.Receipts__r) {
                        if (receipt.Processed_For_Credit_Card__c == true) {
                            continue;
                        }

                    //try {
                        Decimal transactionAmt = receipt.Receipt_Amount_Project_Currency__c;
                        if (transactionAmt == null || transactionAmt <= 0) {
                            continue;
                        }
    
                        Date comparisonDate = receipt.Value_Date__c;
                        if (comparisonDate == null) {
                            continue;
                        }
    
                        Integer daysDiff = reservationDate.daysBetween(comparisonDate);
                        Boolean withinWindow = (daysDiff <= maxDays);
                            
                        Decimal capExemptedAmount = 0;
                        Decimal oneTime50kExemptedAmount = 0;
                        Decimal chargeableAmount = 0;
                        Boolean isFullyExempted = false;

                        if (withinWindow) {
                            Decimal remainingCap = exemptionCap - cumulativeExempted;
                            if (remainingCap < 0) {
                                remainingCap = 0;
                            }

                            if (remainingCap == 0) {
                                capExemptedAmount = 0;
                                chargeableAmount = transactionAmt;
                                isFullyExempted = false;
                            } else if (transactionAmt <= remainingCap) {
                                capExemptedAmount = transactionAmt;
                                chargeableAmount = 0;
                                isFullyExempted = true;
                            } else {
                                capExemptedAmount = remainingCap;
                                chargeableAmount = transactionAmt - remainingCap;
                                isFullyExempted = false;
                            }

                            // If 20% cap was availed on this receipt, mark the flag
                            // so 50k exemption is blocked for this unit going forward
                            if (capExemptedAmount > 0) {
                                unitCCAvailedMap.put(cu.Id, true);
                                unitCCFlagUpdates.put(cu.Id, true);
                            }

                        } else {
                            // Outside grace period — 20% cap does not apply
                            capExemptedAmount = 0;
                            chargeableAmount = transactionAmt;
                            isFullyExempted = false;

                            // 50k one-time exemption only for outside grace period
                            // and only if 20% cap was never availed for this unit
                            Boolean availed50k = unitCCAvailedMap.containsKey(cu.Id)
                                ? unitCCAvailedMap.get(cu.Id)
                                : false;

                            if (chargeableAmount > 0 && !availed50k) {
                                if (chargeableAmount <= ONE_TIME_EXEMPTION_50K) {
                                    oneTime50kExemptedAmount = chargeableAmount;
                                    chargeableAmount = 0;
                                    isFullyExempted = true;
                                } else {
                                    oneTime50kExemptedAmount = ONE_TIME_EXEMPTION_50K;
                                    chargeableAmount = chargeableAmount - ONE_TIME_EXEMPTION_50K;
                                    isFullyExempted = false;
                                }

                                unitCCAvailedMap.put(cu.Id, true);
                                unitCCFlagUpdates.put(cu.Id, true);
                            }
                        }

                        cumulativeExempted += capExemptedAmount;
                        unitCapUpdates.put(cu.Id, cumulativeExempted);
                        unitExemptedMap.put(cu.Id, cumulativeExempted);

                        receiptsToUpdate.add(new Receipt__c(
                            Id = receipt.Id,
                            Processed_For_Credit_Card__c = true,
                            Service_Charge_Percent__c = serviceChargePercent
                        ));

                        if (!isFullyExempted && chargeableAmount > 0) {
                            validReceiptForInvCreationList.add(
                                new CreateInvoiceController.ReceiptChargesWrapper(receipt.Id, chargeableAmount)
                            );
                        }
    
                    /*} catch (Exception e) {
                        System.debug('Error processing Receipt Id ' + receipt.Id + ': ' + e.getMessage());
                    }*/
                }
            }
    
            if (!receiptsToUpdate.isEmpty()) {
                update receiptsToUpdate;
            }
    
            Set<Id> unitIdsToUpdate = new Set<Id>();
            unitIdsToUpdate.addAll(unitCapUpdates.keySet());
            unitIdsToUpdate.addAll(unitCCFlagUpdates.keySet());
    
            if (!unitIdsToUpdate.isEmpty()) {
                List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
    
                for (Id unitId : unitIdsToUpdate) {
                    Customer_Unit__c cuUpdate = new Customer_Unit__c(Id = unitId);
    
                    if (unitCapUpdates.containsKey(unitId)) {
                        cuUpdate.CC_Total_Exempted_Amount__c = unitCapUpdates.get(unitId);
                    }
    
                    if (unitCCFlagUpdates.containsKey(unitId)) {
                        cuUpdate.Availed_CC_Exemption__c = unitCCFlagUpdates.get(unitId);
                    }
    
                    unitsToUpdate.add(cuUpdate);
                }
    
                if(!unitsToUpdate.isEmpty()) {
                    update unitsToUpdate;
                }
            }
    
            if (!validReceiptForInvCreationList.isEmpty()) {
                CreateInvoiceController.createInvoiceForServiceCharge(validReceiptForInvCreationList);
            }
         }
         catch (Exception e) {
            Database.rollback(sp);
            System.debug('CreditCardChargesBatch execute rolled back: ' + e.getMessage());
            throw e;
         }
         finally {
            Constants.batchName = '';
        }
         
    }

    public void finish(Database.BatchableContext bc) {
        //Database.executebatch(new OracleResyncBatch('Transaction'),5);

    }
}