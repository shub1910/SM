public class BulkBookingQueueableHandler implements Queueable {
    // Class variables
    private List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper> inventoryList;
    private String leadId;
    private String BookingBatchId;
    private InventoryBookingControllerBulk.tokenPaymentDetailsWrapper tokenPaymentDetails;
    private List<CreateBuyersController.BuyerWrapper> listOfBuyers;
    private List<InventoryBookingControllerBulk.DealsSplitWrapper> dealSplitDetails;
    private List<InventoryBookingControllerBulk.SalesExecutiveDealsSplit> salesExecutiveDealsSplitData;
    private Decimal availableDepositedAmount;
    private Id eligibleDiscountId;
    private InventoryBookingControllerBulk.agencyWrapper agencyWrapperParam;
    private Boolean iseoipopcheckoff;
    private String jvname;
    private String JVMoneyCollectedBy;
    private String JVPayment;
    private Integer batchSize;
    private Integer startIndex;
    private String dealType;
    private String fgrRecordId;
    private String bookingType;
    private Map<String, Object> params;

    // Constructor
    public BulkBookingQueueableHandler(
        List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper> inventoryList, String leadId, String BookingBatchId,
        InventoryBookingControllerBulk.tokenPaymentDetailsWrapper tokenPaymentDetails, List<CreateBuyersController.BuyerWrapper> listOfBuyers,
        List<InventoryBookingControllerBulk.DealsSplitWrapper> dealSplitDetails,
        List<InventoryBookingControllerBulk.SalesExecutiveDealsSplit> salesExecutiveDealsSplitData,
        Decimal availableDepositedAmount, Id eligibleDiscountId, InventoryBookingControllerBulk.agencyWrapper agencyWrapperParam,
        Boolean iseoipopcheckoff, String jvname, String JVMoneyCollectedBy, String JVPayment,String fgrRecordId, Integer startIndex,
        Integer batchSize, Map<String, Object> params
    ) {
        this.inventoryList = inventoryList;
        this.leadId = leadId;
        this.BookingBatchId = BookingBatchId;
        this.tokenPaymentDetails = tokenPaymentDetails;
        this.listOfBuyers = listOfBuyers;
        this.dealSplitDetails = dealSplitDetails;
        this.salesExecutiveDealsSplitData = salesExecutiveDealsSplitData;
        this.availableDepositedAmount = availableDepositedAmount;
        this.eligibleDiscountId = eligibleDiscountId;
        this.agencyWrapperParam = agencyWrapperParam;
        this.iseoipopcheckoff = iseoipopcheckoff;
        this.jvname = jvname;
        this.JVMoneyCollectedBy = JVMoneyCollectedBy;
        this.JVPayment = JVPayment;
        this.fgrRecordId = fgrRecordId;
        this.startIndex = startIndex;
        this.batchSize = batchSize;
        this.params = params;
        this.dealType = String.valueOf(params.get('dealType'));
        this.bookingType = String.valueOf(params.get('bookingType') != null ? params.get('bookingType') : '');
        System.debug('tdebug: jvname: BulkBookingQueueableHandler '+jvname);
    }

    // Main execute method
    public void execute(QueueableContext ctx) {
        Savepoint sp = Database.setSavepoint();
        Set<Id> invIdsForException = new Set<Id> ();
        try {
            Integer endIndex = Math.min(startIndex + batchSize, inventoryList.size());
            List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper> currentBatch = new List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper>();
            
            for(Integer i = startIndex; i < endIndex; i++) {
                currentBatch.add(inventoryList[i]);
            }

            if(!currentBatch.isEmpty()) {
                for(InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper wrapper :currentBatch) {
                    Inventory__c inv = wrapper.inventory;
                    invIdsForException.add(inv.Id);
                }      
            }

            // Initialize maps for processing
            Map<Id, Inventory__c> inventoryMap = new Map<Id, Inventory__c>();
            Map<Id, Set<Id>> inventoryIdToSetOfPromotionsIdsMap = new Map<Id, Set<Id>>();
            Map<String, List<InventoryBookingControllerBulk.OtherChargesWrapper>> inventoryIdToListOfOtherChargesMap = new Map<String, List<InventoryBookingControllerBulk.OtherChargesWrapper>>();
            Map<Id, Id> inventoryIdSelectedPaymentPlanId = new Map<Id, Id>();
            Map<Id, List<InventoryBookingControllerBulk.scheduledPPLineItems>> inventoryIdtoListOfScheduledPPLineItems = new Map<Id, List<InventoryBookingControllerBulk.scheduledPPLineItems>>();
            Decimal updatedAvailableEOIDepositedAmount = 0;

            // Step 1: Process Inventories
            processInventories(currentBatch, inventoryMap, inventoryIdToSetOfPromotionsIdsMap);
            
            // Step 1.2: Process EOi
            EOI__c eoiRecord = getEOIRecord(tokenPaymentDetails.eoiReferenceNumber);
            String flyin = (eoiRecord != null && eoiRecord.FlyIn__c != null) ? eoiRecord.FlyIn__c : 'No';
            
            // Step 2: Create and insert Sales Bookings
            sbookingWrapper result = createSalesBookings(currentBatch);
             Lead  leadRecord = [SELECT id, LeadSource from Lead where id =:leadId]; //K2
            List<Sales_Booking__c> bookingsToInsert = result.bookings;
            for (Sales_Booking__c objSB : bookingsToInsert) {
                if(!String.isBlank(fgrRecordId)){
                    objSB.FGR__c = true;
                }
                if(dealType != null) {
                    objSB.Deal_Type__c = dealType;
                }
                if(String.isNotBlank(bookingType)) {
                    objSB.Booking_Type__c = bookingType;
                }
                objSB.Booking_Batch__c = BookingBatchId;
                objSB.FlyIn__c = flyin;

                 if(leadRecord.LeadSource =='FTHB' || eoiRecord?.Lead__r?.LeadSource =='FTHP'){    //K2
                    objSB.FTHB__c =true;
                }else{
                    objSB.FTHB__c =false;
                }                                     //K2
            }
            insert bookingsToInsert;

            
            // Step 3: Create Customer Units
            List<Customer_Unit__c> unitsToInsert = new List<Customer_Unit__c>();
            for(Integer i = 0; i < currentBatch.size(); i++) {
                Customer_Unit__c unit = createCustomerUnit(currentBatch[i], bookingsToInsert[i], inventoryIdToListOfOtherChargesMap, updatedAvailableEOIDepositedAmount);
                unitsToInsert.add(unit);
                System.debug('currentBatch[i].selectedPaymentPlan=='+ currentBatch[i].selectedPaymentPlan);
                System.debug('urrentBatch[i].scheduledPPLineItemsData=='+currentBatch[i].scheduledPPLineItemsData);
                // Store payment plan info
                inventoryIdSelectedPaymentPlanId.put(currentBatch[i].inventory.Id, currentBatch[i].selectedPaymentPlan);
                inventoryIdtoListOfScheduledPPLineItems.put(currentBatch[i].inventory.Id, currentBatch[i].scheduledPPLineItemsData);
            }
            insert unitsToInsert;

            //adarsh - Step to create Furniture Payment Plan
            FurniturePackageHelper.createFurniturePaymentPlan(unitsToInsert,null, true);

            // Step 4: Process Documents
            processDocuments(bookingsToInsert, unitsToInsert, result.fileDatas);

            // Step 5: Process Other Charges
            List<Customer_Unit_Other_Charges__c> otherChargestoInsert = new List<Customer_Unit_Other_Charges__c>();
            for(Customer_Unit__c unit : unitsToInsert) {
                if(inventoryIdToListOfOtherChargesMap.containsKey(unit.Inventory__c)) {
                    otherChargestoInsert.addAll(createCustomerUnitOtherCharges(unit, inventoryIdToListOfOtherChargesMap.get(unit.Inventory__c), unit.Sales_Booking__c));
                }
            }
            if(!otherChargestoInsert.isEmpty()) {
                insert otherChargestoInsert;
            }

            // Step 6: Update EOI if needed
            if(tokenPaymentDetails.eoiReferenceNumber != null && 
               tokenPaymentDetails.eoiReferenceNumber != '') {
                updateEOI(tokenPaymentDetails.eoiReferenceNumber, availableDepositedAmount, updatedAvailableEOIDepositedAmount);
            }

            // Step 7: Process Payment Plans
            processPaymentPlans(bookingsToInsert, inventoryIdSelectedPaymentPlanId, inventoryIdtoListOfScheduledPPLineItems);

            // Step 8: Process Promotions
            processPromotionsAndCharges(bookingsToInsert, inventoryIdToSetOfPromotionsIdsMap);

            // Step 9: Process Applied Discounts
            processAppliedDiscounts(unitsToInsert);

            // Step 10: Update Customer Unit Status
            updateCustomerUnitStatus(unitsToInsert, bookingsToInsert);

            // Step 11: Update Lead Record Type
            updateLeadRecordType();

            // Step 12: Process Buyer Data List<Sales_Booking__c> bookings
            processBuyerData(bookingsToInsert);
            // Step 13 : Gernrate  URRF 
            // genrateURRF(unitsToInsert);
            Set<Id> recordIdSet = new Set<Id> ();
            for(Customer_Unit__c cu : unitsToInsert){
                recordIdSet.add(cu.Id);
            }

            DP_Plan_Creator.createDPPlan(recordIdSet);
            CreateDrawloopDoc.createDoc(recordIdSet,'','','','URRF');
            // Chain next batch if needed
            if(endIndex < inventoryList.size()) {
                System.enqueueJob(new BulkBookingQueueableHandler (inventoryList, leadId,BookingBatchId, tokenPaymentDetails, listOfBuyers, dealSplitDetails, salesExecutiveDealsSplitData, availableDepositedAmount,
                    eligibleDiscountId, agencyWrapperParam, iseoipopcheckoff, jvname, JVMoneyCollectedBy, JVPayment,fgrRecordId, endIndex, batchSize, params));
            }
            // Account_Currency_Type__c
            List<Fixed_Guaranteed_Returns__c> fgrRecords = [SELECT id, Account_Holder_Name__c, Account_Number__c, Account_Currency_Type__c,
                                                            Bank_Name__c, Branch_Name__c, Swift_Code__c,Third_Party__c FROM 
                                                            Fixed_Guaranteed_Returns__c WHERE Id =: fgrRecordId];
            List<Fixed_Guaranteed_Returns__c> fgrUpdatedList = new List<Fixed_Guaranteed_Returns__c>();
            if(!fgrRecords.isEmpty()){
                fgrUpdatedList = createFGRRecords(fgrRecords[0], unitsToInsert);
                List<ContentDocumentLink> existingLinks = [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :fgrRecords[0].Id];
                attachFGRDocs(existingLinks, fgrUpdatedList, fgrRecords[0].Id);
            }
        } catch(Exception e) {
            Database.rollback(sp);
            createExceptionRecord(e);
            if(!invIdsForException.isEmpty()) {
                List<Inventory__c> inventoryList = new List<Inventory__c> ();
                for(Id invId :invIdsForException) {
                    Inventory__c inv = new Inventory__c();
                    inv.Id = invId;
                    inv.Inventory_Status__c = 'Booking Failed';
                }
                UPDATE inventoryList;
            }

        }
    }
    
    public List<Fixed_Guaranteed_Returns__c> createFGRRecords(Fixed_Guaranteed_Returns__c fgr, List<Customer_Unit__c> unitsToInsert){
        List<Fixed_Guaranteed_Returns__c> fgrList = new List<Fixed_Guaranteed_Returns__c>();
        for(Integer i = 0; i < unitsToInsert.size(); i++) {
            
            Fixed_Guaranteed_Returns__c fgrRec = new Fixed_Guaranteed_Returns__c();
            if(i==0){
                fgrRec.Id = fgr.Id;
            }
            fgrRec.Account_Currency_Type__c = fgr.Account_Currency_Type__c;
            fgrRec.Account_Holder_Name__c = fgr.Account_Holder_Name__c;
            fgrRec.Account_Number__c = fgr.Account_Number__c;
            fgrRec.Bank_Name__c = fgr.Bank_Name__c;
            fgrRec.Branch_Name__c = fgr.Branch_Name__c;
            fgrRec.Swift_Code__c = fgr.Swift_Code__c;
            fgrRec.Third_Party__c = fgr.Third_Party__c;
            fgrRec.Customer_Unit__c = unitsToInsert[i].Id;
            fgrRec.Sales_Booking__c = unitsToInsert[i].Sales_Booking__c;
            fgrRec.Project__c = unitsToInsert[i].Project__c;
            fgrRec.Inventory__c = unitsToInsert[i].Inventory__c;
            fgrRec.Status__c = 'Submitted';
            fgrList.add(fgrRec);
        }
        if(!fgrList.isEmpty()){
            UPSERT fgrList;
        }
        return fgrList;
    }

    public void attachFGRDocs(List<ContentDocumentLink> existingLinks, List<Fixed_Guaranteed_Returns__c> fgrUpdatedList, String recId){
        List<ContentDocumentLink> newLinks = new List<ContentDocumentLink>();
        for(Fixed_Guaranteed_Returns__c fgr : fgrUpdatedList){
            if(fgr.Id != null && fgr.Id != recId){
                for (ContentDocumentLink existing : existingLinks) {
                    newLinks.add(new ContentDocumentLink(
                        ContentDocumentId = existing.ContentDocumentId,
                        LinkedEntityId = fgr.Id,
                        ShareType = 'V',
                        Visibility = 'AllUsers'
                    ));
                }
            }
        }
        if (!newLinks.isEmpty()) {
            insert newLinks;
        }
    }

    private void createExceptionRecord(Exception e) {
        try {        
            Exception__c exceptionRecord = new Exception__c (
                Booking_Batch__c = this.BookingBatchId, Details__c = e.getMessage(),
                Log_Type__c = e.getTypeName(), Line_Number__c = string.valueOf(e.getLineNumber()),
                Class_Name__c = 'BulkBookingQueueableHandler', Stack_Trace__c = e.getStackTraceString().length() > 131072 ? e.getStackTraceString().substring(0, 131072) : e.getStackTraceString() 
            );
            INSERT exceptionRecord;
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 'Error creating Exception__c record: ' + ex.getMessage());
        }
    }
   
    private void processInventories(List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper> batch, Map<Id, Inventory__c> inventoryMap, Map<Id, Set<Id>> inventoryIdToSetOfPromotionsIdsMap) {
        for(InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper wrapper : batch) {
            Inventory__c inv =  wrapper.inventory;      
            // inv.Inventory_Status__c = 'Sold';
            // inventoryMap.put(inv.Id, inv);

            if(wrapper.promotionList != null) {
                for(InventoryBookingControllerBulk.PromotionApplicationsWrapper promotion :wrapper.promotionList) {
                    if(promotion.isAppliedPromotion) {
                        if(!inventoryIdToSetOfPromotionsIdsMap.containsKey(inv.Id)) {
                            inventoryIdToSetOfPromotionsIdsMap.put(inv.Id, new Set<Id>());
                        }
                        inventoryIdToSetOfPromotionsIdsMap.get(inv.Id).add(promotion.promotionId);
                    }
                }
            }
        }
        
        // if(!inventoryMap.isEmpty()) {
        //     update inventoryMap.values();
        // }
    }

    public class sbookingWrapper{
        List<Sales_Booking__c> bookings;
        List<List<InventoryBookingControllerBulk.fileDataWrapper>> fileDatas;
    }
    private sbookingWrapper createSalesBookings(List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper> batch) {
        sbookingWrapper result = new sbookingWrapper();
        List<Sales_Booking__c> bookings = new List<Sales_Booking__c>();
        List<List<InventoryBookingControllerBulk.fileDataWrapper>> fileDatas = new List<List<InventoryBookingControllerBulk.fileDataWrapper>>();

        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours'];
        Map<String, SB_Mode_of_Payment_SLAs__mdt> modeofPyamentVMeta = TaskUtility.getModeOfPaymentsMetadata();

        List<User> lstUser = [Select Id,Name,Profile.Name,ManagerId,Manager.Profile.Name,Manager.ManagerId,Manager.Manager.Profile.Name from User where id =: UserInfo.getUserId() limit 1];
        
        for(InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper wrapper : batch) {
            Sales_Booking__c booking = new Sales_Booking__c();
            List<InventoryBookingControllerBulk.fileDataWrapper> fileData = new List<InventoryBookingControllerBulk.fileDataWrapper>();
            booking.No_of_Booked_Units__c = 1;
            booking.Inventory__c = wrapper.inventory.Id;
            booking.FGR_Thrid_Party__c = !String.isBlank(fgrRecordId) ? true : false;
            booking.List_of_Units__c = wrapper.inventory.Unit_Code__c;
            booking.Total_Booking_Amount_Number__c = wrapper.inventory.Unit_Price_Number__c;
            booking.Total_Token_Amount_Paid_Number__c = wrapper.newTokenAmount;
            booking.Deal_Submission_Date__c = Date.today();
            booking.Project__c = wrapper.inventory.Project__c;
            booking.EOI__c = tokenPaymentDetails.eoiReferenceNumber;
            booking.Mode_of_Payment__c = (String.isNotBlank(wrapper.paymentMode) && wrapper.paymentMode != 'undefined') ?  wrapper.paymentMode : '';
            if(wrapper.fileData != null && !wrapper.fileData.isEmpty()) fileData = wrapper.fileData;
            booking.Deal_Expired_Date_and_Time__c = System.now().addHours(16);
            booking.Lead__c = leadId;
            Integer slaMinutes = 1;
            if(modeofPyamentVMeta.containsKey(booking.Mode_of_Payment__c)){
                slaMinutes =(modeofPyamentVMeta.get(booking.Mode_of_Payment__c).SLA__c != null) ? Integer.ValueOf(modeofPyamentVMeta.get(booking.Mode_of_Payment__c).SLA__c) : Samana_Constants.DEFAULT_SLA;
            } else {
                slaMinutes =Samana_Constants.DEFAULT_SLA;
            }

            slaMinutes =  slaMinutes*60*1000;
            booking.Token_deposit_due_date__c = BusinessHours.add(bh.Id, system.now(), slaMinutes); 
            // Sales team assignments
     /*        if(dealSplitDetails != null && !dealSplitDetails.isEmpty()) {
                booking.Sales_Manager__c = dealSplitDetails[0].actualManagerId;
                booking.Updated_Manager__c = dealSplitDetails[0].selectedManagerId;
                booking.Head_of_Sales__c = (dealSplitDetails[2].actualManagerId != '' && dealSplitDetails[2].actualManagerId != null) ? dealSplitDetails[2].actualManagerId : null;
                booking.Updated_HOS__c = (dealSplitDetails[2].selectedManagerId != '' && dealSplitDetails[2].selectedManagerId != null) ? dealSplitDetails[2].selectedManagerId : null;
                booking.Sales_Director__c = dealSplitDetails.size() > 2 ? (dealSplitDetails[1].actualManagerId != '' && dealSplitDetails[1].actualManagerId != null) ? dealSplitDetails[1].actualManagerId : null : null;
                booking.Updated_Sales_Director__c = dealSplitDetails.size() > 2 ? (dealSplitDetails[1].selectedManagerId != '' && dealSplitDetails[1].selectedManagerId != null) ? dealSplitDetails[1].selectedManagerId : null : null;
            }
             */
            // Sales executive assignments
            booking.Sales_Executive_1__c = salesExecutiveDealsSplitData.size() > 0 ? (salesExecutiveDealsSplitData[0].salesExecutiveId != '' && salesExecutiveDealsSplitData[0].salesExecutiveId != null) ? salesExecutiveDealsSplitData[0].salesExecutiveId : null : null;
            booking.Sales_Executive_2__c = (salesExecutiveDealsSplitData.size() > 1 && salesExecutiveDealsSplitData[1].salesExecutiveId != '' && salesExecutiveDealsSplitData[1].salesExecutiveId != null) ? salesExecutiveDealsSplitData[1].salesExecutiveId : null;
            booking.Sales_Executive_3__c = (salesExecutiveDealsSplitData.size() > 2 && salesExecutiveDealsSplitData[2].salesExecutiveId != '' && salesExecutiveDealsSplitData[2].salesExecutiveId != null) ? salesExecutiveDealsSplitData[2].salesExecutiveId : null;

          /*   if(lstUser != null && lstUser.size() > 0){
                booking.Sales_Executive_1__c = lstUser[0].Id;
                if(lstUser[0].Profile.Name != null && lstUser[0].Profile.Name == 'Sales Manager') {
                    booking.Sales_Manager__c = lstUser[0].Id;  
                    if(lstUser[0].ManagerId != null)  booking.Head_of_Sales__c = lstUser[0].ManagerId;             
                } else if(lstUser[0].Profile.Name != null && lstUser[0].Profile.Name == 'Sales VP') {
                    booking.Sales_Manager__c = lstUser[0].Id;    
                    booking.Head_of_Sales__c = lstUser[0].Id;            
                } else {
                    if(lstUser[0].ManagerId != null) booking.Sales_Manager__c = lstUser[0].ManagerId;    
                    if(lstUser[0].Manager.ManagerId != null) booking.Head_of_Sales__c = lstUser[0].Manager.ManagerId;
                }
            
            }
             */
            booking.Agency__c = agencyWrapperParam?.agencyId;
            booking.Unregistered_Agency_Name__c = agencyWrapperParam?.unregistredAgency;
            // booking.No_POP_EOI__c = iseoipopcheckoff;
            
            if(String.isNotBlank(jvname)) {
                booking.JV_name__c = jvname;
                booking.JV_Money_Collected_By__c = JVMoneyCollectedBy;
                booking.JV_Payment__c = JVPayment;
            }
            System.debug('tdebug: jvname: '+jvname);

            // Status flags
            if((dealSplitDetails[0].actualManagerId != '' && dealSplitDetails[0].selectedManagerId != '') && 
               (dealSplitDetails[0].actualManagerId != dealSplitDetails[0].selectedManagerId)) {
                booking.Change_in_Sales_Manager__c = true;
            }

            if(wrapper.newTokenAmount < wrapper.inventory.Token_Amount_Number__c) {
                booking.Token_Change__c = true;
            }

            if(wrapper.isChangedScheduledPPLineItems) {
                booking.Payment_Plan_Change__c = true;
            }

            if(wrapper.isDiscountApplied) {
                booking.Reduction_in_price__c = true;
            }


            booking.Campaign__c = (listOfBuyers != null && !listOfBuyers.isEmpty()) ? listOfBuyers[0].campaign: null;
        
            bookings.add(booking);
            fileDatas.add(fileData);
            
        }
        
        result.bookings = bookings;
        result.fileDatas = fileDatas;
        // return bookings;
        return result;
    }

    private Decimal getCUVatRateBasedOnTopology(String topology){
        Decimal vatRate = Decimal.valueOf(Label.Vat_Rate);
        Map<String, Decimal> topologyToPercentageMap = new Map<String, Decimal>{
            'Commercial'=> vatRate,
            'Retail'=> vatRate,
            'Commercial Office'=> vatRate
        };

        Decimal result = 0;
        if(String.isBlank(topology))    return result;
        result = topologyToPercentageMap.get(topology);

        return result != null ? result : 0;
    }

    private Customer_Unit__c createCustomerUnit(
        InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper wrapper,
        Sales_Booking__c booking,
        Map<String, List<InventoryBookingControllerBulk.OtherChargesWrapper>> inventoryIdToListOfOtherChargesMap,
        Decimal updatedAvailableEOIDepositedAmount
    ) {
        Customer_Unit__c unit = new Customer_Unit__c();
        
        // Basic fields
        unit.Sales_Booking__c = booking.Id;
        unit.VAT_Rate__c = getCUVatRateBasedOnTopology(wrapper.inventory.Topology__c);
        unit.Inventory__c = wrapper.inventory.Id;
        unit.Name = wrapper.inventory.Unit_Name__c;
        unit.Project__c = wrapper.inventory.Project__c;
        unit.Token_Amount_Number__c = wrapper.newTokenAmount;
        unit.Furniture_Package__c = wrapper.selectedFurniture != null ? wrapper.selectedFurniture : null;
        //changes - Amar Mishra added the mappings for the missing fields from inventory to customer unit
        //unit.Unit_Type__c = wrapper.inventory.Unit_Type__c;
        unit.Furnitured__c = wrapper.inventory.Furnished__c;
        //unit.Parking_slot__c = wrapper.inventory.Parking_slot__c;
        unit.Maid_Room__c = wrapper.inventory.Maid_s_Room__c;
        //End of changes- Amar Mishra
        unit.No_of_Bedrooms__c = wrapper.inventory.No_of_Bedrooms__c != null ? 
        Integer.valueOf(wrapper.inventory.No_of_Bedrooms__c) : null;
        unit.Unit_Price_Number__c = wrapper.inventory.Unit_Price_Number__c;
        unit.Building__c = wrapper.inventory.Building__c;
        unit.Gross_Area_Sq_Ft__c = wrapper.inventory.Gross_Area__c; 

        // Discount fields
        unit.Discount__c = (wrapper.inventory.Applicable_Discoount__c != null && 
                           Integer.valueOf(wrapper.inventory.Applicable_Discoount__c) != 0) ? 
                           wrapper.inventory.Applicable_Discoount__c : 0;
        unit.Discount_Amount_Number__c = (wrapper.discountAmount != null && 
                                        Integer.valueOf(wrapper.discountAmount) != 0) ? 
                                        wrapper.discountAmount : 0;
        Decimal adminFeesTotal = 0;
            for(InventoryBookingControllerBulk.OtherChargesWrapper oc : wrapper.listOfOtherCharges){
                if(oc.chargesName == 'Administration Fees'){
                    adminFeesTotal += oc.chargesAmount != null ? oc.chargesAmount : 0;
            }
        }

        Decimal finalOtherCharges = (wrapper.otherCharges != null ? wrapper.otherCharges : 0) - adminFeesTotal;
        // Charges and Prices
      //  unit.Other_Charges_Number__c = finalOtherCharges;  - DP 6th May 2025 - Commented this line as Other_Charges_Number__c logic is moved to CustomerUnitOtherChargesHandler

        unit.Selling_Price_Number__c = (wrapper.sellingPrice != null) ? wrapper.sellingPrice : 0;
        unit.VAT_Amount__c = (unit.VAT_Rate__c / 100) * unit.Selling_Price_Number__c;

        // JV related fields
        System.debug('tdebug: jvname: ccu '+jvname);
        System.debug('tdebug: wrapper.newjvamount: '+wrapper?.newjvamount);
        System.debug('tdebug: unit.Selling_Price_Number__c: '+unit?.Selling_Price_Number__c );
        if(String.isNotBlank(jvname)) {
            unit.Selling_Price_Number__c = (wrapper.newjvamount != null) ? wrapper.newjvamount : 0;
            unit.JV_Selling_Price_Difference__c = ((wrapper.sellingPrice != null) ? 
                                                  wrapper.sellingPrice : 0) - wrapper.newjvamount;
        }
        System.debug('tdebug: unit.Selling_Price_Number__c: after '+unit?.Selling_Price_Number__c );
        //System.debug('tdebug: wrapper.selectedFurniture '+wrapper.selectedFurniture );

        //unit.Furniture_Package__c = (wrapper.selectedFurniture != null) ? wrapper.selectedFurniture : null;
        //unit.Furnitured__c = (wrapper.selectedFurniture != null) ? 'Yes' : 'No';
        // Registration and VAT fields
        unit.Registration_Fees_Number__c = (wrapper.regisFees != null) ? wrapper.regisFees : 0;
        unit.Registration_Percent__c = (wrapper.regisFeesPercentage != null) ? wrapper.regisFeesPercentage : 0;
        //unit.VAT_Amount__c = (wrapper.vatAmount != null) ? wrapper.vatAmount : 0; - DP 6th May 2025 - Commented this line as code already exists for line 414
        //unit.VAT_Rate__c = (wrapper.vatRate != null) ? wrapper.vatRate : 0;
        unit.VAT_Usages_Type__c = (wrapper.inventory.Usage_Type__c != null) ?  wrapper.inventory.Usage_Type__c : null;
        unit.Apartment_Type__c = (wrapper.inventory.Topology__c != null) ? wrapper.inventory.Topology__c : null;
        unit.UnitType__c = (wrapper.inventory.Unit_Type__c != null) ? wrapper.inventory.Unit_Type__c : null;


        // Registration Fees with VAT
        unit.Registration_Fees_with_VAT__c = (unit.Registration_Fees_Number__c != null && wrapper.regFeesVatRate != null) ? unit.Registration_Fees_Number__c + ((unit.Registration_Fees_Number__c * wrapper.regFeesVatRate)/100) : 0;

        // Project related dates
        unit.SPA_Anticipated_Completion_Date__c = wrapper.inventory.Project__c != null ? wrapper.inventory.Project__r.Anticipated_Completion_Date__c : null;

        // Token amounts
     //   unit.Net_Amount_Number__c = (wrapper.netAmount != null) ? wrapper.netAmount : 0; - DP 6th May 2025 - Commented this line as Net Amount logic is moved to CustomerUnitOtherChargesHandler
        unit.EOI_Token_Amount__c = (wrapper.eoiAmount != null) ? wrapper.eoiAmount : 0;
        unit.POP_Token_Amount__c = (wrapper.popAmount != null) ? wrapper.popAmount : 0;
        unit.Trade_in_Token_Amount__c = (wrapper.tradeinAmount != null) ? wrapper.tradeinAmount : 0;

        // Handle Registration Fees Other Charges
        if(unit.Registration_Fees_Number__c != 0) {
            InventoryBookingControllerBulk.OtherChargesWrapper ocWrapper = new InventoryBookingControllerBulk.OtherChargesWrapper();
            ocWrapper.chargesName = 'Registration Fees';
            ocWrapper.chargesId = null;
            ocWrapper.chargesAmount = (unit.Registration_Fees_with_VAT__c != 0) ? 
            unit.Registration_Fees_with_VAT__c : unit.Registration_Fees_Number__c;
            ocWrapper.chargesType = (unit.Registration_Percent__c != 0) ? 'Percentage' : 'Amount';
            ocWrapper.chargesPercentageRate = unit.Registration_Percent__c;
            ocWrapper.chargesVatRate = (wrapper.regFeesVatRate != null && wrapper.regFeesVatRate != 0) ? 
            wrapper.regFeesVatRate : 0;

            if(inventoryIdToListOfOtherChargesMap.containsKey(unit.Inventory__c)) {
                inventoryIdToListOfOtherChargesMap.get(unit.Inventory__c).add(ocWrapper);
            } else {
                inventoryIdToListOfOtherChargesMap.put(unit.Inventory__c, new List<InventoryBookingControllerBulk.OtherChargesWrapper>{ocWrapper});
            }
        }

        // If there are existing other charges from wrapper, add them too
        if(wrapper.listOfOtherCharges != null && !wrapper.listOfOtherCharges.isEmpty()) {
            if(inventoryIdToListOfOtherChargesMap.containsKey(unit.Inventory__c)) {
                inventoryIdToListOfOtherChargesMap.get(unit.Inventory__c).addAll(wrapper.listOfOtherCharges);
            } else {
                inventoryIdToListOfOtherChargesMap.put(unit.Inventory__c, wrapper.listOfOtherCharges);
            }
        }

        // Update EOI Deposited Amount
        if(unit.EOI_Token_Amount__c != null) {
            updatedAvailableEOIDepositedAmount += unit.EOI_Token_Amount__c;
        }

        return unit;
    }
    
    private void processDocuments(List<Sales_Booking__c> bookings, List<Customer_Unit__c> units, List<List<InventoryBookingControllerBulk.fileDataWrapper>> fileDatas) {
        List<Document__c> documentsToInsert = new List<Document__c>();
        
        for(Customer_Unit__c unit : units) {
            // Create standard documents (SPA and URRF)
            documentsToInsert.add(new Document__c(
                Sales_Booking__c = unit.Sales_Booking__c,
                Lead__c = leadId,
                Customer_Unit__c = unit.Id,
                Document_Type__c = 'Signed SPA'
            ));
            
            documentsToInsert.add(new Document__c(
                Sales_Booking__c = unit.Sales_Booking__c,
                Lead__c = leadId,
                Customer_Unit__c = unit.Id,
                Document_Type__c = 'Signed URRF'
            ));
        }

        // Handle proof of payment documents if uploaded
        List<ContentDocumentLink> toInsertCDLs = new List<ContentDocumentLink>();
        Integer index = 0;
        System.debug('fileDatas=='+JSON.serializePretty(fileDatas));
        List<Sales_Booking__c> updateSB = new List<Sales_Booking__c>();
        for(Sales_Booking__c itr : bookings){
            List<InventoryBookingControllerBulk.fileDataWrapper> fileData = fileDatas[index];
            if(fileData != null && !fileData.isEmpty()){
                for(InventoryBookingControllerBulk.fileDataWrapper data : fileData){
                    toInsertCDLs.add(new ContentDocumentLink(
                        LinkedEntityId = itr.Id,
                        ShareType = 'I',
                        ContentDocumentId = data.contentDocumentId
                    ));
                }
            } else {
                updateSB.add(new Sales_Booking__c(Id = itr.Id, No_POP_EOI__c = true));
            }
            index += 1;
        }
        System.debug('tokenPaymentDetails?.eoiReferenceNumber: '+tokenPaymentDetails.eoiReferenceNumber);
        if(tokenPaymentDetails?.eoiReferenceNumber != null){
            System.debug('tokenPaymentDetails?.eoiReferenceNumber: in '+tokenPaymentDetails.eoiReferenceNumber);
            for(
                ContentDocumentLink itr : [SELECT LinkedEntityId, ContentDocumentId, ContentDocument.Title, ContentDocument.LatestPublishedVersion.Document_Type__c  FROM ContentDocumentLink  WHERE LinkedEntityId  =:tokenPaymentDetails.eoiReferenceNumber AND ContentDocument.LatestPublishedVersion.Document_Type__c = 'Proof of Payment']
            ){
                System.debug('tokenPaymentDetails?.eoiReferenceNumber: itr.Title '+itr.ContentDocument.Title);
                System.debug('tokenPaymentDetails?.eoiReferenceNumber: Document_Type__c '+itr.ContentDocument.LatestPublishedVersion.Document_Type__c);
                for(Sales_Booking__c bookingItr : bookings){
                    toInsertCDLs.add(new ContentDocumentLink(
                        LinkedEntityId = bookingItr.Id,
                        ShareType = 'I',
                        ContentDocumentId = itr.ContentDocumentId
                    ));
                }
            }
        }
        // if(tokenPaymentDetails.fileData != null) {
        //     for(InventoryBookingControllerBulk.fileDataWrapper itr : tokenPaymentDetails.fileData) {
        //         Document__c doc = new Document__c(
        //             Sales_Booking__c = bookings[0].Id, // Attach to first booking
        //             File_URL__c = '/'+itr.contentVersionId,
        //             Lead__c = leadId,
        //             Document_Type__c = 'Proof of Payment',
        //             Sub_Type__c = 'Token Amount Proof of Payment',
        //             FileExtension__c = itr.fileType
        //         );
        //         documentsToInsert.add(doc);
        //     }
        // }
        
        if(!toInsertCDLs.isEmpty()) {
            insert toInsertCDLs;
        }
        if(updateSB != null && !updateSB.isEmpty()) {
            System.debug('updateSB: '+JSON.serialize(updateSB));
            update updateSB;
        }
        if(!documentsToInsert.isEmpty()) {
          // insert documentsToInsert;
            
            // Process file attachments if POP documents exist
            if(tokenPaymentDetails.fileData != null && !tokenPaymentDetails.fileData.isEmpty()) {
                processFileAttachments(documentsToInsert, bookings[0].Id);
            }
        }else{
            Sales_Booking__c itrSB= new Sales_Booking__c(Id = bookings[0].Id );
            itrSB.No_POP_EOI__c = true;

            update itrSB;
        }
    }

    private void processFileAttachments(List<Document__c> documents, Id bookingId) {
        Map<String, Document__c> documentInsertMap = new Map<String, Document__c>();
        Map<String, Map<String, String>> docnametoproofOfPaymentDocMap = 
            new Map<String, Map<String, String>>();
        
        List<Document__c> proofOfPaymentDocs = [SELECT Id, Name, Document_Type__c, Lead__c, Sales_Booking__c, FileExtension__c FROM Document__c WHERE Document_Type__c = 'Proof of Payment' AND Sales_Booking__c =:bookingId AND Lead__c =:leadId];
        
        for(Document__c doc : proofOfPaymentDocs) {            
            documentInsertMap.put(doc.Name, doc);
        }

        List<Id> cvIds = new List<Id>();
        for(InventoryBookingControllerBulk.fileDataWrapper itr :tokenPaymentDetails.fileData) {
            if(!cvIds.contains(itr.contentVersionId)) {                
                cvIds.add(itr.contentVersionId);
            }
        }
        
        Map<Id, Blob> cvIdToBlob = DocumentListUploadFileController.getContentVersionBlobs(cvIds);
        List<ContentVersion> toUpdateCV = new List<ContentVersion>();
        Map<String, ContentVersion> documentFileInsertMap = new Map<String, ContentVersion>();

        Integer index = 0;
        for(InventoryBookingControllerBulk.fileDataWrapper itr : tokenPaymentDetails.fileData) {

            toUpdateCV.add(new ContentVersion(    Id = itr.contentVersionId,   Document_Type__c = 'Proof of Payment'            ));

            if(index < proofOfPaymentDocs.size()) {
                Document__c currentDoc = proofOfPaymentDocs[index];
                
                ContentVersion cv = new ContentVersion(
                    Title = itr.filename,  PathOnClient = '/' + itr.filename,   VersionData = cvIdToBlob.get(itr.contentVersionId),   IsMajorVersion = true
                );
                documentFileInsertMap.put(currentDoc.Name, cv);
                

                docnametoproofOfPaymentDocMap.put(
                    currentDoc.Name,
                    new Map<String, String> { 'docType' => 'Proof of Payment', 'Document_Type__c' => 'Proof of Payment', 'fileType' => currentDoc.FileExtension__c,
                        'FileExtension__c' => currentDoc.FileExtension__c, 'docId' => currentDoc.Id,
                        'Id' => currentDoc.Id, 'recordId' => currentDoc.Sales_Booking__c,  'Sales_Booking__c' => currentDoc.Sales_Booking__c
                    }
                );
                index++;
            }
        }

        if(!toUpdateCV.isEmpty()) {            
            update toUpdateCV;
        }

        if(!documentFileInsertMap.isEmpty()) {
            DocumentListUploadFileController.insertfileData(
                documentFileInsertMap,    documentInsertMap,  docnametoproofOfPaymentDocMap,   bookingId
            );
        }
    }

    private void updateEOI(String eoiReferenceNumber, Decimal availableDepositedAmount, Decimal updatedAmount) {
        EOI__c eoi = new EOI__c (ID = eoiReferenceNumber, Deposit_Amount__c = availableDepositedAmount - updatedAmount, Status__c = 'Allocated');
        update eoi;
    }

    public static EOI__c getEOIRecord(Id eoiId) {
        if (eoiId == null ){return null;}
        List<EOI__c> eoiList = [SELECT Id, FlyIn__c,Lead__r.LeadSource FROM EOI__c WHERE Id = :eoiId LIMIT 1];
        return eoiList.isEmpty() ? null : eoiList[0];
    }
    

    private List<Customer_Unit_Other_Charges__c> createCustomerUnitOtherCharges(Customer_Unit__c unit, List<InventoryBookingControllerBulk.OtherChargesWrapper> otherCharges, Id bookingId) {
        List<Customer_Unit_Other_Charges__c> chargesList = new List<Customer_Unit_Other_Charges__c>();
        for(InventoryBookingControllerBulk.OtherChargesWrapper oc : otherCharges) {
            Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
                Charges_Name__c = oc.chargesName,
                Other_Charge__c = oc.chargesId,
                Amount__c = oc.chargesAmount,
                Type__c = oc.chargesType,
                Rate__c = oc.chargesPercentageRate,
                VAT_Rate__c = oc.chargesVatPercentage,
                Immediate_Registration_fees__c = oc.immediateRegistrationFees,
                Sales_Booking__c = bookingId,
                Customer_Unit__c = unit.Id
            );
            chargesList.add(charge);
        }
        
        return chargesList;
    }

    private void processAppliedDiscounts(List<Customer_Unit__c> units) {
        if(eligibleDiscountId != null) {
            List<Applied_Discount__c> appliedDiscounts = new List<Applied_Discount__c>();
            for(Customer_Unit__c unit : units) {
                appliedDiscounts.add(new Applied_Discount__c(Customer_Unit__c = unit.Id, Eligible_Discount__c = eligibleDiscountId));
            }
            if(!appliedDiscounts.isEmpty()) { insert appliedDiscounts; }
        }
    }
    
    private void processPaymentPlans(List<Sales_Booking__c> bookings, Map<Id, Id> inventoryIdSelectedPaymentPlanId,
        Map<Id, List<InventoryBookingControllerBulk.scheduledPPLineItems>> inventoryIdtoListOfScheduledPPLineItems) {
        Map<Id, Payment_Plan__c> paymentPlanMap = new Map<Id, Payment_Plan__c> ();
        if(!inventoryIdSelectedPaymentPlanId.values().isEmpty()) {
            paymentPlanMap = new Map<Id, Payment_Plan__c> ([SELECT Id, X100_With_ROI__c,Type__c, DP_Split__c,DP_Percentage__c FROM Payment_Plan__c WHERE Id IN :inventoryIdSelectedPaymentPlanId.values()]);
        }

        System.debug('==IN processPaymentPlans');
        // Get milestone metadata
        Map<Id, Decimal> milestoneIdToMilestoneDays = new Map<Id, Decimal>();
        Map<Id, Decimal> milestoneIdToMilestoneMonths = new Map<Id, Decimal>();
        Map<Id, String> milestoneIdToMilestoneName = new Map<Id, String>();
        Map<String, String> milestoneIdToEventType = new Map<String, String>();
        
        for(Payment_Milestones__c payMS : [SELECT Id, Days__c, Name, Milestone_Event__c, Event_Type__c, Months__c FROM Payment_Milestones__c]) {
            milestoneIdToEventType.put(payMS.Id, payMS.Event_Type__c);
            milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
            milestoneIdToMilestoneMonths.put(payMS.Id, payMS.Months__c);
            milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
        }

        List<Selected_Payment_Plan__c> selectedPPList = new List<Selected_Payment_Plan__c>();
        List<Aggregated_Payment_Line_Item__c> agreementPPLineItemsList = new List<Aggregated_Payment_Line_Item__c>();
        List<Payment_Line_Item__c> paymentLineItemList = new List<Payment_Line_Item__c>();
        
        // Query all customer units in one go to avoid SOQL limits
        List<Customer_Unit__c> allUnits = [SELECT Id, Unit_Price_Number__c, Selling_Price_Number__c, VAT_Amount__c, Inventory__c, Sales_Booking__c FROM Customer_Unit__c WHERE Sales_Booking__c IN :bookings];
        
        Map<Id, List<Customer_Unit__c>> bookingToUnitsMap = new Map<Id, List<Customer_Unit__c>>();
        for(Customer_Unit__c unit : allUnits) {
            if(!bookingToUnitsMap.containsKey(unit.Sales_Booking__c)) {
                bookingToUnitsMap.put(unit.Sales_Booking__c, new List<Customer_Unit__c>());
            }
            bookingToUnitsMap.get(unit.Sales_Booking__c).add(unit);
        }

        List<Receipt__c> receipts = new List<Receipt__c> ();
        if(String.isNotEmpty(tokenPaymentDetails.eoiReferenceNumber)) {
            receipts = [SELECT Id, EOI__c, Sales_Booking__c, Customer_Unit__c, Sync_Receipt_to_Oracle__c, Unidentified__c, Approved_By_Finance__c, Is_Converted_To_Identified__c FROM Receipt__c WHERE EOI__c =:tokenPaymentDetails.eoiReferenceNumber];
        }
        // List<Receipt__c> receipts = [SELECT Id, EOI__c, Sales_Booking__c, Customer_Unit__c, Sync_Receipt_to_Oracle__c, Unidentified__c FROM Receipt__c WHERE EOI__c =:tokenPaymentDetails.eoiReferenceNumber];
        List<Receipt__c> receiptsToUpdate = new List<Receipt__c>();

        System.debug('==IN bookings='+bookings);
        for(Sales_Booking__c booking : bookings) {
            List<Customer_Unit__c> units = bookingToUnitsMap.get(booking.Id);
            System.debug('==IN units='+units);
            if(units == null) continue;
            
            for(Customer_Unit__c unit : units) {
                // Create Selected Payment Plan
                ID paymentPlanId = inventoryIdSelectedPaymentPlanId.get(unit.Inventory__c);

                Payment_Plan__c pp = paymentPlanMap.get(paymentPlanId);
                if (pp != null) {
                    booking.DP_Split__c = pp.DP_Split__c != null ? pp.DP_Split__c:'No';
                    booking.DP_Split_Percentage__c = pp.DP_Percentage__c != null ? pp.DP_Percentage__c:0;
                }
                Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c( Sales_Booking__c = booking.Id,
                    Customer_Unit__c = unit.Id, Payment_Plan__c = paymentPlanId,
                    Is_Active__c = true, 
                    Version__c = 1, 
                    Plan_With_ROI__c = paymentPlanMap.get(paymentPlanId).X100_With_ROI__c,
                    Type__c = paymentPlanMap.get(paymentPlanId).Type__c
                );
                selectedPPList.add(spp);
                System.debug('==IN units='+selectedPPList);                    
                System.debug('Receipts: ' + receipts);

                for (Receipt__c receipt : receipts) {  
                    receipt.Sales_Booking__c = booking.Id;   
                    receipt.Customer_Unit__c =  unit.Id;
                    receipt.Is_Converted_To_Identified__c = true;
                    if(receipt.Approved_By_Finance__c) {
                        receipt.Sync_Receipt_to_Oracle__c = true; 
                    } else {
                        receipt.Sync_Receipt_to_Oracle__c = false; 
                    }
                    receipt.Unidentified__c = false;       
                    receiptsToUpdate.add(receipt);
                    System.debug('Updated Receipt: ' + receiptsToUpdate);
                }

                // Create Aggregated Payment Line Items
                List<InventoryBookingControllerBulk.scheduledPPLineItems> scheduledItems = inventoryIdtoListOfScheduledPPLineItems.get(unit.Inventory__c);
                
                if(scheduledItems != null) {
                    Date todaysDateForAggregated;
                    for(InventoryBookingControllerBulk.scheduledPPLineItems scheduledItem : scheduledItems) {
                        Aggregated_Payment_Line_Item__c aggLineItem = createAggregatedPaymentLineItem(
                            scheduledItem, booking.Id, booking.CreatedDate,
                            milestoneIdToMilestoneName, milestoneIdToEventType,
                            milestoneIdToMilestoneDays, milestoneIdToMilestoneMonths,
                            todaysDateForAggregated
                        );
                        
                        if(aggLineItem.Payment_Date__c != null) {
                            todaysDateForAggregated = aggLineItem.Payment_Date__c;
                        }
                        System.debug('aggLineItem==='+ aggLineItem);
                        agreementPPLineItemsList.add(aggLineItem);
                    }
                }
            }
        }

        if (!receiptsToUpdate.isEmpty()) {
            update receiptsToUpdate;
        }


        System.debug('paymentLineItemList==='+ selectedPPList);
        // Insert Selected Payment Plans
        if(!selectedPPList.isEmpty()) {
            insert selectedPPList;
        }
             System.debug('agreementPPLineItemsList==='+ agreementPPLineItemsList);
        // Insert Aggregated Payment Line Items
        if(!agreementPPLineItemsList.isEmpty() && !Test.isRunningTest()) {
            insert agreementPPLineItemsList;
            
            // Create standard Payment Line Items
            Date todaysDate;
            for(Selected_Payment_Plan__c spp : selectedPPList) {
                Customer_Unit__c unit = [SELECT  Selling_Price_Number__c, VAT_Amount__c,VAT_Rate__c, Inventory__c FROM Customer_Unit__c WHERE Id =:spp.Customer_Unit__c];
                List<InventoryBookingControllerBulk.scheduledPPLineItems> scheduleItems = inventoryIdtoListOfScheduledPPLineItems.get(unit.Inventory__c);
                Decimal totalAmountWithVAT = unit.Selling_Price_Number__c + (unit.VAT_Amount__c != null ? unit.VAT_Amount__c : 0);
                if(scheduleItems != null) {
                    for(InventoryBookingControllerBulk.scheduledPPLineItems item : scheduleItems) {
                        Payment_Line_Item__c lineItem = createPaymentLineItem(
                            item, spp, unit.Selling_Price_Number__c, agreementPPLineItemsList, milestoneIdToMilestoneName, milestoneIdToEventType, todaysDate ,unit.VAT_Rate__c );
                        if(lineItem.Payment_Date__c != null) {                            todaysDate = lineItem.Payment_Date__c;
                        }
                        paymentLineItemList.add(lineItem);
                    }
                }
            }
            System.debug('paymentLineItemList==='+ paymentLineItemList);
            if(!paymentLineItemList.isEmpty()) { 
                PaymentPlanUtil.sortAndarrange(paymentLineItemList);
                insert paymentLineItemList;
            }
        }
    }


    private void updateCustomerUnitStatus(List<Customer_Unit__c> units, List<Sales_Booking__c> bookings) {
        Map<Id, Sales_Booking__c> bookingMap = new Map<Id, Sales_Booking__c>(bookings);
        List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
        List<Sales_Booking__c> bookingToUpdate = new List<Sales_Booking__c>();
        
        for(Customer_Unit__c unit : units) {
            Sales_Booking__c booking = bookingMap.get(unit.Sales_Booking__c);
            if(booking == null) continue;
            unit.Customer_Code__c = unit.Customer_Unit_Code__c;
            if(booking.Token_Change__c || booking.Payment_plan_Change__c || booking.Change_in_Sales_Manager__c) {
                unit.Status__c = 'Booking Under Approval';
                booking.Deal_status__c = 'Booking Under Approval';
            } else {
                unit.Status__c = 'Under Verification';
                booking.Deal_status__c = 'URRF Sent';
            }
            booking.Customer_Unit_Id__c = unit.Id;              //Added by Deepak
            bookingToUpdate.add(booking);
            unitsToUpdate.add(unit);
        }
        if(!bookingToUpdate.isEmpty() && !Test.isRunningTest()) { update bookingToUpdate; }
        if(!unitsToUpdate.isEmpty() && !Test.isRunningTest()) { update unitsToUpdate; }
    }

    private void updateLeadRecordType() {

        System.debug('==updateLeadRecordType==');
        if(String.isNotBlank(leadId)) {
            RecordType businessRT;
            RecordType personRT;
            
            for(RecordType rt : [SELECT Id, Name, DeveloperName FROM RecordType WHERE sObjectType = 'Lead']) {
                if(rt.DeveloperName == 'Business_Lead') {
                    businessRT = rt;
                } else if(rt.DeveloperName == 'Person_Lead') {
                    personRT = rt;
                }
            }
            
            Lead leadObj = [SELECT Id, FirstName, RecordTypeId, RecordType.Name, LastName, Phone, Email, Company 
                           FROM Lead WHERE Id = :leadId];

            Lead leadToUpdate = new Lead(
                Id = leadObj.Id,
                RecordTypeId = String.isNotBlank(leadObj.Company) ? businessRT.Id : personRT.Id,
                status ='Closed Won', //K1
                Lead_Sub_Status__c =null //K1
            );
            UPDATE leadToUpdate;
        }
    }

    private void processBuyerData(List<Sales_Booking__c> bookings) {
        if(listOfBuyers != null && !listOfBuyers.isEmpty()) {
            CreateBuyersController.insertBuyersData(listOfBuyers, bookings);
        }
    }

    private void processPromotionsAndCharges( List<Sales_Booking__c> bookings, Map<Id, Set<Id>> inventoryIdToSetOfPromotionsIdsMap) {
        List<Promotion_Offered__c> promotionOfferedList = new List<Promotion_Offered__c>();

        // Query all customer units in one go
        List<Customer_Unit__c> allUnits = [SELECT Id, Inventory__c, Sales_Booking__c FROM Customer_Unit__c WHERE Sales_Booking__c IN :bookings];
        
        for(Customer_Unit__c unit : allUnits) {
            if(inventoryIdToSetOfPromotionsIdsMap.containsKey(unit.Inventory__c)) {
                for(Id promId : inventoryIdToSetOfPromotionsIdsMap.get(unit.Inventory__c)) {
                    promotionOfferedList.add(new Promotion_Offered__c(
                        Promotion__c = promId,
                        Customer_Unit__c = unit.Id,
                        Sales_Booking__c = unit.Sales_Booking__c
                    ));
                }
            }
        }
        
        if(!promotionOfferedList.isEmpty()) {
            insert promotionOfferedList;
        }
    }

    private Aggregated_Payment_Line_Item__c createAggregatedPaymentLineItem( InventoryBookingControllerBulk.scheduledPPLineItems scheduledItem,
        Id bookingId, DateTime createdDate,
        Map<Id, String> milestoneIdToMilestoneName, Map<String, String> milestoneIdToEventType,
        Map<Id, Decimal> milestoneIdToMilestoneDays, Map<Id, Decimal> milestoneIdToMilestoneMonths,
        Date todaysDateForAggregated
    ) {
        createdDate = System.now();
        Aggregated_Payment_Line_Item__c aggLineItem = new Aggregated_Payment_Line_Item__c();
        aggLineItem.Installment__c = scheduledItem.SPName;
        aggLineItem.Percent__c = scheduledItem.SPPercent;
        aggLineItem.Due_Type__c = scheduledItem.DueType;

        // Calculate Payment Date based on milestone type
        if(milestoneIdToMilestoneName.containsKey(scheduledItem.SPPayment_Milestone)) {
            String milestoneName = milestoneIdToMilestoneName.get(scheduledItem.SPPayment_Milestone);
            
            String eventType = milestoneIdToEventType.get(scheduledItem.SPPayment_Milestone);
            if ((eventType != null && eventType.containsIgnoreCase('Percentage') || milestoneName == 'On Completion') && scheduledItem.SPDate != null) {
                aggLineItem.Payment_Date__c = scheduledItem.SPDate;
            }else if(milestoneName.containsIgnoreCase('Immediate')) {
                aggLineItem.Payment_Date__c =  System.today();//scheduledItem.SPDate != null ? 
                   // scheduledItem.SPDate : System.today();
                todaysDateForAggregated = aggLineItem.Payment_Date__c;
                
                System.debug('Inside immediate => Payment_Date__c => ' + 
                    aggLineItem.Payment_Date__c + ' todaysDateForAggregated => ' + todaysDateForAggregated);
            } 
            else if(milestoneName.containsIgnoreCase('Due On')) {
                aggLineItem.Payment_Date__c = scheduledItem.SPDate != null ? 
                    scheduledItem.SPDate : 
                    (todaysDateForAggregated != null ? todaysDateForAggregated.addMonths(1) : null);
                todaysDateForAggregated = aggLineItem.Payment_Date__c;
                
                System.debug('Inside due on => Payment_Date__c => ' + 
                    aggLineItem.Payment_Date__c + ' todaysDateForAggregated => ' + todaysDateForAggregated);
            }
            else if(milestoneName.containsIgnoreCase('BOOKING DATE') && 
                    milestoneIdToEventType.containsKey(scheduledItem.SPPayment_Milestone)) {
                
                
                if(eventType.containsIgnoreCase('Months') &&  milestoneIdToMilestoneMonths.containsKey(scheduledItem.SPPayment_Milestone)) {
                    Decimal months = milestoneIdToMilestoneMonths.get(scheduledItem.SPPayment_Milestone);
                    System.debug('months => ' + months);
                    System.debug('scheduledItem.SPDate => ' + scheduledItem.SPDate);
                    System.debug('createdDate => ' + createdDate);
                    aggLineItem.Payment_Date__c =  createdDate.addMonths(Integer.valueOf(months)).date();//scheduledItem.SPDate != null ? 
                       // scheduledItem.SPDate : 
                       
                } else if(eventType.containsIgnoreCase('Days') && 
                        milestoneIdToMilestoneDays.containsKey(scheduledItem.SPPayment_Milestone)) {

                    Decimal days = milestoneIdToMilestoneDays.get(scheduledItem.SPPayment_Milestone);
                    System.debug('days => ' + days);
                    System.debug('scheduledItem.SPDate => ' + scheduledItem.SPDate);
                    System.debug('createdDate => ' + createdDate);
                    aggLineItem.Payment_Date__c =   createdDate.addDays(Integer.valueOf(days)).date(); 
                } else {
                    // aggLineItem.Payment_Date__c = scheduledItem.SPDate != null ? 
                    //     scheduledItem.SPDate : 
                    //     (payDate != null ? payDate.Date() : null);
                }
            }
            else {
                // aggLineItem.Payment_Date__c = scheduledItem.SPDate != null ? 
                //     scheduledItem.SPDate : 
                //     (payDate != null ? payDate.Date() : null);
            }
        }

        // Set remaining fields
        aggLineItem.Payment_Milestone__c = scheduledItem.SPPayment_Milestone;
        aggLineItem.Sales_Booking__c = bookingId;
        aggLineItem.Version__c = 1;
        aggLineItem.Is_Active__c = true;
            return aggLineItem;
    }

    public Payment_Line_Item__c createPaymentLineItem(
        InventoryBookingControllerBulk.scheduledPPLineItems item,
        Selected_Payment_Plan__c spp,
        Decimal unitPrice,
        List<Aggregated_Payment_Line_Item__c> aggLineItems,
        Map<Id, String> milestoneIdToMilestoneName,
        Map<String, String> milestoneIdToEventType,
        Date todaysDate,Decimal Vatrate
    ) {
        Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,            Installment__c = item.SPName,VAT_Rate__c = Vatrate,
            Due_Amount_Number__c = (unitPrice * item.SPPercent / 100) ,            Milestone__c = item.SPPayment_Milestone,
            Percent__c = item.SPPercent,            Due_Type__c = item.DueType
        );

        // Link to matching aggregated line item
        for(Aggregated_Payment_Line_Item__c aggItem : aggLineItems) {
            if(aggItem.Installment__c == item.SPName && aggItem.Payment_Milestone__c == item.SPPayment_Milestone) {
                lineItem.Aggregated_Payment_Line_Item__c = aggItem.Id;         lineItem.Payment_Date__c = aggItem.Payment_Date__c;
                break;
            }
        }

        // Set payment date based on milestone type
        /*
        if(milestoneIdToMilestoneName.containsKey(item.SPPayment_Milestone)) {
            String milestoneName = milestoneIdToMilestoneName.get(item.SPPayment_Milestone);
            
            if(milestoneName.containsIgnoreCase('Immediate')) {
                lineItem.Payment_Date__c = item.SPDate != null ? item.SPDate : System.today();
                todaysDate = lineItem.Payment_Date__c;
            } 
            else if(milestoneName.containsIgnoreCase('Due On')) {
                lineItem.Payment_Date__c = item.SPDate != null ? 
                    item.SPDate : (todaysDate != null ? todaysDate.addMonths(1) : null);
                todaysDate = lineItem.Payment_Date__c;
            }

            
        }*/

        return lineItem;
    }
}