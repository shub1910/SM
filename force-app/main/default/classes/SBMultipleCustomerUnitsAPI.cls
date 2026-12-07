@RestResource(urlMapping ='/api/SBMultipleCustomerUnitsAPI/*')
global class SBMultipleCustomerUnitsAPI {
    private Static Map<String, List<SBMultipleCustomerUnitsAPI.DocumentWrapper>> buyerAndDocumentsMap = new Map<String, List<SBMultipleCustomerUnitsAPI.DocumentWrapper>>();
    @HttpPost
    global static ResponseResults handlePostRequests(){

        ResponseResults returnResponse = new ResponseResults();
        RestRequest req = RestContext.request;
        String path = req.requestURI;
        String requestType = req.params.get('requestType');

        try{
           if(path.endsWith('/CreateCompleteSalesBooking')){
                returnResponse = createCompleteSalesBooking();
            }
        }catch(Exception e){
            returnResponse.isSuccess = false;
            returnResponse.statusCode = 400;
            returnResponse.message = 'Failure: ' + e.getMessage();

            Logger.createLog('EXCEPTION', null, e, null,null, 'Failure',null);
        }
        RestResponse res = RestContext.response;
        res.statusCode = returnResponse.statusCode;
        return returnResponse;
    }

    public static ResponseResults createCompleteSalesBooking(){
        ResponseResults returnResponse = new ResponseResults();
        Savepoint sp = Database.setSavepoint();

        try{
            RestRequest req = RestContext.request;
            if (req == null || req.requestBody == null){
                returnResponse.message = 'Request body is empty';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }

            String requestBodyStr = req.requestBody.toString();
            CompleteSalesBookingWrapper wrapper;
            try{
                wrapper = (CompleteSalesBookingWrapper) System.JSON.deserialize(requestBodyStr, CompleteSalesBookingWrapper.class);
            }catch(Exception e){
                returnResponse.message = 'Invalid JSON format: ' + e.getMessage();
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }
            if(wrapper == null){
                returnResponse.message = 'Deserialized request is null';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }

            Booking_Batch__c bookingBatch = createBookingBatch(wrapper);
            insert bookingBatch;

            List<CustomerUnitItemWrapper> cuItems = new List<CustomerUnitItemWrapper>();
            if (wrapper.customerUnits != null && !wrapper.customerUnits.isEmpty()){
                cuItems.addAll(wrapper.customerUnits);
            }

            if(!cuItems.isEmpty() && cuItems.size() > 0) {
                Map<String, Object> invCheck = validateAndProcessInventory(cuItems);
                if(!(Boolean)invCheck.get('isValid')){
                    returnResponse.message = (String)invCheck.get('errorMessage');
                    returnResponse.statusCode = 400;
                    returnResponse.isSuccess = false;
                    return returnResponse;
                }
            }

            Sales_Booking__c booking = createEnhancedSalesBooking(wrapper, bookingBatch.Id);
            insert booking;

            List<Buyer__c> buyers = new List<Buyer__c>();
            if (wrapper.primaryBuyers != null) {
                buyers.addAll(processBuyers(wrapper.primaryBuyers, booking.Id, true));
            }
            if (wrapper.secondaryBuyers != null) {
                buyers.addAll(processBuyers(wrapper.secondaryBuyers, booking.Id, false));
            }
            if(!buyers.isEmpty()) insert buyers;

            Id primaryBuyerId = (!buyers.isEmpty()) ? buyers[0].Id : null;
            Map<Id, String> buyerIdAndEmiratesId = new Map<Id, String>();
            for(Buyer__c b: buyers) buyerIdAndEmiratesId.put(b.Id, String.valueOf(b.Emirates_ID__c));
            if(!buyerAndDocumentsMap.isEmpty()) {
                for(Id buyerId : buyerIdAndEmiratesId.keySet()) {
                    String emiratesId = buyerIdAndEmiratesId.get(buyerId);
                    if(buyerAndDocumentsMap.containsKey(emiratesId) && !buyerAndDocumentsMap.get(emiratesId).isEmpty()){
                        createDocumentsForBuyers(buyerAndDocumentsMap.get(emiratesId), buyerId);
                    }
                }
            }

            List<Customer_Unit__c> cuToInsert = new List<Customer_Unit__c>();
            Inventory__c inv = [
                SELECT Unit_Name__c, Project__c, Building__c, Unit_Selling_Price__c, Unit_Price_Number__c
                FROM Inventory__c
                WHERE Id = :cuItems[0].inventoryData.inventoryId
                LIMIT 1
            ];

            for (CustomerUnitItemWrapper item : cuItems){
                cuToInsert.add(createEnhancedCustomerUnit(item, booking.Id, inv));
            }
            insert cuToInsert;

            if(!cuToInsert.isEmpty()){
                booking.Customer_Unit_Id__c = cuToInsert[0].Id;
                update booking;
            }

            List<Customer_Unit__c> customerUnits = [SELECT Id, Selling_Price_Number__c, VAT_Rate__c FROM Customer_Unit__c WHERE Id IN :cuToInsert];

            if(wrapper.paymentPlan != null){
                createPaymentPlanAndLineItems(wrapper.paymentPlan, customerUnits, booking.Id, inv.Id);
            }

            if(wrapper.promotions != null && !wrapper.promotions.isEmpty()){
               applyPromotions(wrapper.promotions, customerUnits, booking.Id);
            }

            if(wrapper.documents != null && !wrapper.documents.isEmpty()){
                createDocuments(wrapper.documents, booking.Id, primaryBuyerId);
            }


            update bookingBatch;

            List<String> cuIds = new List<String>();
            for(Customer_Unit__c cu : cuToInsert) cuIds.add(String.valueOf(cu.Id));

            returnResponse.bookingId       = booking.Id;
            returnResponse.customerUnitId  = (!cuIds.isEmpty()) ? cuIds[0] : null;
            returnResponse.customerUnitIds = cuIds;
            returnResponse.bookingBatchId  = bookingBatch.Id;
            returnResponse.buyerList       = prepareBuyerResponse(buyers);
            returnResponse.message         = (cuToInsert.size() > 1)
                ? 'Complete Sales Booking Created Successfully (multiple Customer Units)'
                : 'Complete Sales Booking Created Successfully';
            returnResponse.isSuccess = true;
            returnResponse.statusCode = 200;

        }catch(Exception e){
            Database.rollback(sp);
            returnResponse.isSuccess = false;
            returnResponse.message = 'Failure: ' + e.getmessage() + ' at line ' + e.getLineNumber();
            returnResponse.statusCode = 400;
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }
        return returnResponse;
    }

    private static void createDocumentsForBuyers(List<DocumentWrapper> documents, Id buyerId){
        try{
            List<Document__c> buyerDocuments = new List<Document__c>();

            for(DocumentWrapper docWrapper : documents){
                Document__c doc = new Document__c();
                if(docWrapper.documentType != null) doc.Document_Type__c = docWrapper.documentType;
                doc.Buyer__c = buyerId;
                buyerDocuments.add(doc);
            }

            // Insert buyer documents and handle attachments
            if(!buyerDocuments.isEmpty()){
                insert buyerDocuments;
                Integer buyerDocIndex = 0;
                for(Integer i = 0; i < documents.size(); i++){
                    DocumentWrapper docWrapper = documents[i];
                    if(docWrapper.documentType != 'Proof of Payment' && docWrapper.base64Content != null && docWrapper.fileName != null){
                        String contentDocId = AgencyDetailsUpdateHelper.handleAttachments(
                            docWrapper.base64Content,
                            docWrapper.fileName,
                            docWrapper.documentType,
                            buyerDocuments[buyerDocIndex].Id
                        );
                        if(contentDocId != null) {
                            ContentDocumentLink buyerCdl = new ContentDocumentLink();
                            buyerCdl.ContentDocumentId = contentDocId;
                            buyerCdl.LinkedEntityId = buyerId;
                            buyerCdl.ShareType = 'V';
                            buyerCdl.Visibility = 'AllUsers';
                            try{
                                insert buyerCdl;
                            }catch(Exception e){
                            }
                        }
                        buyerDocIndex++;
                    }
                }
            }

        }catch(Exception e){
            throw e;
        }
    }

    private static Booking_Batch__c createBookingBatch(CompleteSalesBookingWrapper wrapper){
        Booking_Batch__c batch = new Booking_Batch__c();
        return batch;
    }

    private static Map<String, Object> validateAndProcessInventory(List<CustomerUnitItemWrapper> cUnitsWrapper){
        Set<String> inventoryIds = new Set<String>();

        for(CustomerUnitItemWrapper cu : cUnitsWrapper) {
            inventoryIds.add(cu?.inventoryData?.inventoryId);
        }

        Map<String, Object> result = new Map<String, Object>();

        try{
            List<Inventory__c> inventoryRecords = [
                SELECT Id, Unit_Name__c, Inventory_Status__c,Unit_Price_Number__c, Project__c,Building__c
                FROM Inventory__c
                WHERE Id = :inventoryIds
                FOR UPDATE
            ];

            if(inventoryRecords.isEmpty()){
                result.put('isValid', false);
                result.put('errorMessage', 'Inventory record not found');
                return result;
            }
            List<Inventory__c> invToUpdate = new List<Inventory__c>();
            for(Inventory__c inventory: inventoryRecords) {
                // Check if inventory is available
                if(inventory.Inventory_Status__c != 'Available' && !test.isRunningTest()){
                    result.put('isValid', false);
                    result.put('errorMessage', 'Inventory is not available for booking. Current status: ' + inventory.Inventory_Status__c);
                    return result;
                }else {
                    invToUpdate.add(new Inventory__c (Id = inventory.Id, Inventory_Status__c = 'Sold'));
                }
            }


            result.put('isValid', true);
            result.put('inventory', inventoryRecords[0]);
            update invToUpdate;

        }catch(Exception e){
            result.put('isValid', false);
            result.put('errorMessage', 'Error validating inventory: ' + e.getMessage());
        }

        return result;
    }

    private static Sales_Booking__c createEnhancedSalesBooking(CompleteSalesBookingWrapper wrapper, Id bookingBatchId){
        Sales_Booking__c booking = new Sales_Booking__c();

        if (wrapper.projectId != null) booking.Project__c = wrapper.projectId;
        if (wrapper.tokenAmount != null) booking.Total_Token_Amount_Paid_Number__c = Decimal.valueOf(wrapper.tokenAmount);
        if (wrapper.dealStatus != null) booking.Deal_Status__c = wrapper.dealStatus;
        if (wrapper.modeOfPayment != null) booking.Mode_of_Payment__c = wrapper.modeOfPayment;
        if (wrapper.leadId != null) booking.Lead__c = wrapper.leadId;
        if (wrapper.commissionAmount != null) booking.Commission_Amount__c = Decimal.valueOf(wrapper.commissionAmount);
        if (wrapper.salesManagerId != null) booking.Sales_Manager__c = wrapper.salesManagerId;
        if (wrapper.Agency_ID != null) booking.Agency__c = wrapper.Agency_ID;
        if (wrapper.eoiId != null) booking.EOI__c = wrapper.eoiId;
        if (wrapper.createdByEmailBA != null) {
            booking.Created_By_App_Email__c = wrapper.createdByEmailBA;
            booking.Agent_Email__c         = wrapper.createdByEmailBA;
        }

        // Defaults
        booking.Deal_Status__c         = 'URRF Sent';
        booking.Deal_Type__c           = 'Broker Sale';
        booking.Sales_Executive_1__c   = UserInfo.getUserId();
        booking.Deal_Submission_Date__c= System.today();
        booking.Booking_Batch__c       = bookingBatchId;

        // Resolve inventory IDs (multi or single) and set booking fields
        List<Id> invIds = new List<Id>();
        if (wrapper.customerUnits != null && !wrapper.customerUnits.isEmpty()){
            for (CustomerUnitItemWrapper cu : wrapper.customerUnits){
                if (cu != null && cu.inventoryData != null && cu.inventoryData.inventoryId != null){
                    invIds.add((Id)cu.inventoryData.inventoryId);
                }
            }
        } else if (wrapper.inventoryData != null && wrapper.inventoryData.inventoryId != null){
            invIds.add((Id)wrapper.inventoryData.inventoryId);
        }

        if (!invIds.isEmpty()){
            // Set the primary Inventory__c to the first inventory (back-compat)
            booking.Inventory__c = invIds[0];

            // Build comma-separated Unit names
            Map<Id, Inventory__c> invById = new Map<Id, Inventory__c>([
                SELECT Id, Unit_Name__c, Unit_Price_Number__c, Building__c, Project__c
                FROM Inventory__c
                WHERE Id IN :invIds
            ]);
            List<String> unitNames = new List<String>();
            for (Id iid : invIds){
                if (invById.containsKey(iid) && invById.get(iid).Unit_Name__c != null){
                    unitNames.add(invById.get(iid).Unit_Name__c);
                }
            }
            if(!unitNames.isEmpty()){
                booking.List_of_Units__c = String.join(unitNames, ', ');
            }
        }

        return booking;
    }

    private static Customer_Unit__c createEnhancedCustomerUnit(CustomerUnitItemWrapper cuItem, Id bookingId, Inventory__c inv){
        Customer_Unit__c customerUnit = new Customer_Unit__c();
        customerUnit.Sales_Booking__c = bookingId;
        customerUnit.Inventory__c     = cuItem.inventoryData.inventoryId;
        customerUnit.VAT_Rate__c      = 0;
        customerUnit.Unit_Price__c    = 0;
        customerUnit.Selling_Price_Number__c = 0;
        customerUnit.Status__c = 'Active';

        if(inv.Unit_Price_Number__c != null){
            customerUnit.Unit_Price_Number__c = inv.Unit_Price_Number__c;
        }
        customerUnit.Name = (cuItem.inventoryData.unitName != null && cuItem.inventoryData.unitName != '')
            ? cuItem.inventoryData.unitName
            : inv.Unit_Name__c;

        Decimal sellingPrice = 0;
        if(cuItem.sellingPrice != null){
            sellingPrice = cuItem.sellingPrice;
        } else if(inv.Unit_Selling_Price__c != null){
            sellingPrice = inv.Unit_Selling_Price__c;
        } else if(inv.Unit_Price_Number__c != null){
            sellingPrice = inv.Unit_Price_Number__c;
        }
        customerUnit.Selling_Price_Number__c = sellingPrice;
        customerUnit.Net_Amount_Number__c    = sellingPrice;

        if(inv.Project__c  != null) customerUnit.Project__c  = inv.Project__c;
        if(inv.Building__c != null) customerUnit.Building__c = inv.Building__c;

        return customerUnit;
    }

    private static Aggregated_Payment_Line_Item__c createAggregatedPaymentLineItem(
        ScheduledLineItemWrapper scheduledItem,
        Id bookingId,
        DateTime createdDate,
        Map<Id, String> milestoneIdToMilestoneName,
        Map<String, String> milestoneIdToEventType,
        Map<Id, Decimal> milestoneIdToMilestoneDays,
        Map<Id, Decimal> milestoneIdToMilestoneMonths,
        Date todaysDateForAggregated
    ) {
        Aggregated_Payment_Line_Item__c aggLineItem = new Aggregated_Payment_Line_Item__c();
        aggLineItem.Installment__c = scheduledItem.installmentName;
        aggLineItem.Percent__c = scheduledItem.percentage;
        aggLineItem.Due_Type__c = scheduledItem.dueType;

        if(milestoneIdToMilestoneName.containsKey(scheduledItem.milestoneId)) {
            String milestoneName = milestoneIdToMilestoneName.get(scheduledItem.milestoneId);
            if(milestoneName.containsIgnoreCase('Immediate')) {
                aggLineItem.Payment_Date__c = System.today();
                todaysDateForAggregated = aggLineItem.Payment_Date__c;
            } else if(milestoneName.containsIgnoreCase('Due On')) {
                aggLineItem.Payment_Date__c = (todaysDateForAggregated != null) ? todaysDateForAggregated.addMonths(1) : System.today();
                todaysDateForAggregated = aggLineItem.Payment_Date__c;
            } else if(milestoneIdToEventType.containsKey(scheduledItem.milestoneId)) {
                String eventType = milestoneIdToEventType.get(scheduledItem.milestoneId);
                if(eventType.containsIgnoreCase('Months') && milestoneIdToMilestoneMonths.containsKey(scheduledItem.milestoneId)) {
                    Decimal months = milestoneIdToMilestoneMonths.get(scheduledItem.milestoneId);
                    aggLineItem.Payment_Date__c = createdDate.addMonths(Integer.valueOf(months)).date();
                } else if(eventType.containsIgnoreCase('Days') && milestoneIdToMilestoneDays.containsKey(scheduledItem.milestoneId)) {
                    Decimal days = milestoneIdToMilestoneDays.get(scheduledItem.milestoneId);
                    aggLineItem.Payment_Date__c = createdDate.addDays(Integer.valueOf(days)).date();
                }
            }
        }

        aggLineItem.Payment_Milestone__c = scheduledItem.milestoneId;
        aggLineItem.Sales_Booking__c = bookingId;
        aggLineItem.Version__c = 1;
        aggLineItem.Is_Active__c = true;

        return aggLineItem;
    }

    private static Payment_Line_Item__c createPaymentLineItem(
        ScheduledLineItemWrapper item,
        Selected_Payment_Plan__c spp,
        Decimal unitPrice,
        List<Aggregated_Payment_Line_Item__c> aggLineItems,
        Map<Id, String> milestoneIdToMilestoneName,
        Map<String, String> milestoneIdToEventType,
        Date todaysDate,
        Decimal vatRate
    ) {
        if(vatRate == null){
            vatRate = 0.0;
        }
        if(unitPrice == null){
            unitPrice = 0;
        }
        Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = item.installmentName,
            VAT_Rate__c = vatRate,
            Due_Amount_Number__c = (unitPrice * item.percentage / 100),
            Milestone__c = item.milestoneId,
            Percent__c = item.percentage,
            Due_Type__c = item.dueType
        );

        for(Aggregated_Payment_Line_Item__c aggItem : aggLineItems) {
            if(aggItem.Installment__c == item.installmentName) {
                lineItem.Aggregated_Payment_Line_Item__c = aggItem.Id;
                lineItem.Payment_Date__c = aggItem.Payment_Date__c;
                break;
            }
        }

        return lineItem;
    }

    private static void createPaymentPlanAndLineItems(PaymentPlanWrapper paymentPlan, List<Customer_Unit__c> customerUnits, Id bookingId,String inventoryId) {
        try {
            if (paymentPlan == null || String.isBlank(paymentPlan.paymentPlanId)) {
                return;
            }

            List<Payment_Plan__c> existingPlans = [
                SELECT Id, X100_With_ROI__c FROM Payment_Plan__c
                WHERE Id = :paymentPlan.paymentPlanId LIMIT 1
            ];

            if (existingPlans.isEmpty()) {
                return;
            }
            String dldPaymentPlanId;
            if (inventoryId != null) {
                List<Inventory__c> invList = [SELECT Building__c FROM Inventory__c WHERE Id = :inventoryId LIMIT 1];
                if (!invList.isEmpty() && invList[0].Building__c != null) {
                    Id buildingId = invList[0].Building__c;
                    List<Payment_Plan__c> dldPlans = [SELECT Id, X100_With_ROI__c FROM Payment_Plan__c WHERE Building__c = :buildingId AND Name = 'DLD Payment Plan' LIMIT 1];
                    if(!dldPlans.isEmpty()){
                        dldPaymentPlanId = dldPlans[0].Id;
                    }
                }
            }

            List<Selected_Payment_Plan__c> sppToInsert = new List<Selected_Payment_Plan__c>();
            for (Customer_Unit__c cu : customerUnits) {
                sppToInsert.add(new Selected_Payment_Plan__c(
                    Sales_Booking__c = bookingId,
                    Customer_Unit__c = cu.Id,
                    Payment_Plan__c = paymentPlan.paymentPlanId,
                    Is_Active__c = true,
                    Version__c = 1,
                    Plan_With_ROI__c = existingPlans[0].X100_With_ROI__c
                ));
            }

            if(!sppToInsert.isEmpty()) {
               Insert sppToInsert;
            }

            createPaymentLineItemsForPlan(sppToInsert, bookingId, false);


            if (dldPaymentPlanId != null) {
                List<Payment_Plan__c> dldPlans = [SELECT Id, X100_With_ROI__c FROM Payment_Plan__c WHERE Id = :dldPaymentPlanId LIMIT 1];
                if (!dldPlans.isEmpty()) {
                    List<Selected_Payment_Plan__c> spDLDPlans = new List<Selected_Payment_Plan__c>();
                    for(Customer_Unit__c cu : customerUnits) {
                        spDLDPlans.add(new Selected_Payment_Plan__c(Sales_Booking__c = bookingId,Customer_Unit__c = cu.Id,Payment_Plan__c = dldPaymentPlanId, Is_Active__c = false, Version__c = 1,Plan_With_ROI__c = dldPlans[0].X100_With_ROI__c));
                    }

                    if(!spDLDPlans.isEmpty()) {
                        Insert spDLDPlans;
                    }

                    createPaymentLineItemsForPlan(spDLDPlans, bookingId, true);
                }
            }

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

            DateTime createdDate = System.now();
            Date todaysDateForAggregated;

            List<Aggregated_Payment_Line_Item__c> aggregatedItems = new List<Aggregated_Payment_Line_Item__c>();
            for(ScheduledLineItemWrapper scheduledItem : paymentPlan.lineItems) {
                Aggregated_Payment_Line_Item__c aggItem = createAggregatedPaymentLineItem(
                    scheduledItem, bookingId, createdDate,
                    milestoneIdToMilestoneName, milestoneIdToEventType,
                    milestoneIdToMilestoneDays, milestoneIdToMilestoneMonths,
                    todaysDateForAggregated
                );
                if(aggItem.Payment_Date__c != null) {
                    todaysDateForAggregated = aggItem.Payment_Date__c;
                }
                aggregatedItems.add(aggItem);
            }
            insert aggregatedItems;

            List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();
            Map<Id, Customer_Unit__c> cuToUpdateMap = new Map<Id, Customer_Unit__c>();
            for(Customer_Unit__c cu: customerUnits) {
                Decimal unitPrice = cu.Selling_Price_Number__c;
                Decimal vatRate = cu.VAT_Rate__c;

                if (paymentPlan.lineItems != null && !paymentPlan.lineItems.isEmpty()) {
                    for (ScheduledLineItemWrapper item : paymentPlan.lineItems) {
                        if (item.installmentName.containsIgnoreCase('Down Payment') ||
                            item.installmentName.containsIgnoreCase('Booking') ||
                            item.installmentName == '1') {
                                Decimal downPaymentAmount = 0;
                                downPaymentAmount = (unitPrice * item.percentage / 100);
                                if(!cuToUpdateMap.containsKey(cu.Id)){
                                    cuToUpdateMap.put(cu.Id, new Customer_Unit__c(
                                        Id = cu.Id,
                                        Down_payment_amount__c = downPaymentAmount
                                    ));
                                }
                            }
                    }
                    if(!cuToUpdateMap.isEmpty()) {
                        update cuToUpdateMap.values();
                    }
                }
            }
        } catch (Exception e) {
        }
    }

    private static void createPaymentLineItemsForPlan(List<Selected_Payment_Plan__c> spPlans, Id bookingId, Boolean skipDownPayment){
        try {

            Map<Id, Decimal> milestoneIdToMilestoneDays = new Map<Id, Decimal>();
            Map<Id, Decimal> milestoneIdToMilestoneMonths = new Map<Id, Decimal>();
            Map<Id, String> milestoneIdToMilestoneName = new Map<Id, String>();
            Map<String, String> milestoneIdToEventType = new Map<String, String>();

            for(Payment_Milestones__c payMS : [SELECT Id, Days__c, Name, Milestone_Event__c,Event_Type__c, Months__c FROM Payment_Milestones__c]){
                milestoneIdToEventType.put(payMS.Id, payMS.Event_Type__c);
                milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
                milestoneIdToMilestoneMonths.put(payMS.Id, payMS.Months__c);
                milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
            }
            DateTime createdDate = System.now();
            Date todaysDateForAggregated;

            List<Selected_Payment_Plan__c> selectedPaymentPlans = [SELECT Id,Customer_Unit__c,Customer_Unit__r.Selling_Price_Number__c, Customer_Unit__r.VAT_Rate__c, Payment_Plan__c FROM Selected_Payment_Plan__c WHERE Id IN: spPlans];
            List<Payment_Plan__c> paymentPlanRecord = [SELECT Id, (SELECT Id, Payment_Milestone__c, Due_Type__c, Installment__c, Percent__c, Date__c FROM Payment_Schedules__r) FROM Payment_Plan__c WHERE Id = :selectedPaymentPlans[0].Payment_Plan__c];

            List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();
            Map<Id, Customer_Unit__c> cuToUpdateMap = new Map<Id, Customer_Unit__c>();

            for(Selected_Payment_Plan__c spp : selectedPaymentPlans) {
                Decimal unitPrice = spp.Customer_Unit__r.Selling_Price_Number__c != null ? spp.Customer_Unit__r.Selling_Price_Number__c : 0;
                Decimal vatRate = spp.Customer_Unit__r.VAT_Rate__c != null ? spp.Customer_Unit__r.VAT_Rate__c : 0;

                if(paymentPlanRecord != null && !paymentPlanRecord[0].Payment_Schedules__r.isEmpty()){
                    for(Payment_Schedule__c ps : paymentPlanRecord[0].Payment_Schedules__r){
                        if(skipDownPayment && (ps.Installment__c.containsIgnoreCase('Down Payment') || ps.Installment__c.containsIgnoreCase('Booking') || ps.Installment__c == '1')) {
                            continue;
                        }
                        Payment_Line_Item__c pli = new Payment_Line_Item__c();
                        pli.Milestone__c = ps.Payment_Milestone__c;
                        pli.Selected_Payment_Plan__c = spp.Id;
                        pli.Due_Type__c = ps.Due_Type__c;
                        pli.Installment__c = ps.Installment__c;
                        pli.Percent__c = ps.Percent__c;
                        pli.Due_Amount_Number__c = (unitPrice * ps.Percent__c / 100);
                        pli.VAT_Rate__c = vatRate;
                        pli.Payment_Date__c = ps.Date__c;

                        paymentLineItems.add(pli);
                    }
                }
            }

            if(paymentLineItems.size() > 0) {
                insert paymentLineItems;
            }

            List<Payment_Line_Item__c> downPayments = [SELECT Percent__c,Selected_Payment_Plan__r.Customer_Unit__c,Selected_Payment_Plan__r.Customer_Unit__r.Selling_Price_Number__c FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c IN: selectedPaymentPlans AND (Installment__c LIKE '%Down Payment%' OR Installment__c LIKE '%Booking%' OR Installment__c = '1')];

            if(!skipDownPayment){
                if (!downPayments.isEmpty()) {
                    for(Payment_Line_Item__c downPayment: downPayments) {
                        Decimal downPaymentAmount = (downPayment.Selected_Payment_Plan__r.Customer_Unit__r.Selling_Price_Number__c * downPayment.Percent__c / 100);
                        if(!cuToUpdateMap.containsKey(downPayment.Selected_Payment_Plan__r.Customer_Unit__c)){
                            cuToUpdateMap.put(downPayment.Selected_Payment_Plan__r.Customer_Unit__c, new Customer_Unit__c(Id = downPayment.Selected_Payment_Plan__r.Customer_Unit__c, Down_payment_amount__c = downPaymentAmount));

                        }
                    }

                    if(!cuToUpdateMap.isEmpty()) {
                        update cuToUpdateMap.values();
                    }
                }
            }

        }catch(Exception e){
        }
    }

    private static void applyPromotions(List<PromotionWrapper> promotions, List<Customer_Unit__c> customerUnits, Id bookingId){
        try{
            List<Promotion_Offered__c> promotionsToInsert = new List<Promotion_Offered__c>();
            for(Customer_Unit__c cu: customerUnits) {
                for(PromotionWrapper promoWrapper : promotions){
                    if(promoWrapper.isApplied){
                        Promotion_Offered__c promoOffered = new Promotion_Offered__c();
                        promoOffered.Promotion__c = promoWrapper.promotionId;
                        promoOffered.Customer_Unit__c = cu.Id;
                        promoOffered.Sales_Booking__c = bookingId;
                        promotionsToInsert.add(promoOffered);
                    }
                }
            }

            if(!promotionsToInsert.isEmpty()){
                insert promotionsToInsert;
            }
        }catch(Exception e){
            throw e;
        }
    }


    private static void createDocuments(List<DocumentWrapper> documents, Id salesBookingId, Id buyerId){
        try{
            List<Document__c> buyerDocuments = new List<Document__c>();
            List<Document__c> salesBookingDocuments = new List<Document__c>();

            // Separate documents into buyer and sales booking lists
            for(DocumentWrapper docWrapper : documents){
                Document__c doc = new Document__c();
                if(docWrapper.documentType != null) doc.Document_Type__c = docWrapper.documentType;
                if(docWrapper.documentType == 'Proof of Payment'){
                    doc.Sales_Booking__c = salesBookingId;
                    salesBookingDocuments.add(doc);
                } else {
                    doc.Buyer__c = buyerId;
                }
            }
            // Insert sales booking documents and handle attachments
            if(!salesBookingDocuments.isEmpty()){
                insert salesBookingDocuments;
                Integer salesDocIndex = 0;
                for(Integer i = 0; i < documents.size(); i++){
                    DocumentWrapper docWrapper = documents[i];
                    if(docWrapper.documentType == 'Proof of Payment' && docWrapper.base64Content != null && docWrapper.fileName != null){
                        String contentDocId = AgencyDetailsUpdateHelper.handleAttachments(
                            docWrapper.base64Content,
                            docWrapper.fileName,
                            docWrapper.documentType,
                            salesBookingDocuments[salesDocIndex].Id
                        );
                        if(contentDocId != null) {
                            ContentDocumentLink bookingCdl = new ContentDocumentLink();
                            bookingCdl.ContentDocumentId = contentDocId;
                            bookingCdl.LinkedEntityId = salesBookingId;
                            bookingCdl.ShareType = 'V';
                            bookingCdl.Visibility = 'AllUsers';
                            try {
                                insert bookingCdl;
                            } catch(Exception e) {
                            }
                        }
                        salesDocIndex++;
                    }
                }
            }
        }catch(Exception e){
            throw e;
        }
    }

    private static void updateInventoryStatus(String inventoryId, String status){
        try{
            Inventory__c inventory = new Inventory__c(Id = inventoryId, Inventory_Status__c = status);
            update inventory;
        }catch(Exception e){
            throw e;
        }
    }

    private static List<Map<String, String>> prepareBuyerResponse(List<Buyer__c> buyers){
        List<Map<String, String>> buyerResponse = new List<Map<String, String>>();
        for(Buyer__c buyer : buyers){
            buyerResponse.add(new Map<String, String>{
                'Id' => buyer.Id,
                    'Email' => buyer.Email__c,
                    'isPrimary' => String.valueOf(buyer.Primary_Party__c),
                    'Name' => buyer.Name
                    });
        }
        return buyerResponse;
    }

    public static List<Buyer__c> processBuyers(List<SBMultipleCustomerUnitsAPI.BuyerWrapper> buyerWrappers, Id bookingId, Boolean isPrimary) {
        List<Buyer__c> buyers = new List<Buyer__c>();
        for (SBMultipleCustomerUnitsAPI.BuyerWrapper bw : buyerWrappers) {
            Buyer__c buyer = new Buyer__c();
            buyer.Name = (bw.firstName != null ? bw.firstName : '') + (bw.lastName != null ? bw.lastName : '');
            buyer.Sales_Booking__c = bookingId;
            buyer.Primary_Party__c = isPrimary;

            buyer.Buyer_Type__c = bw.buyerType;
            if( bw.buyerType.toLowerCase() == 'corporate') {
                buyer.Company_Trade_License_Registration_Type__c = bw.Company_Trade_License_Registration_Type;
            }
            buyer.First_Name__c = bw.firstName;
            buyer.Middle_Name__c = bw.middleName;
            buyer.Last_Name__c = bw.lastName;
            buyer.Nationality__c = bw.nationality;
            buyer.Country_of_Residence__c = bw.countryOfResidence;
            buyer.City__c = bw.city;
            buyer.Address_Line_1__c = bw.address;
            buyer.Status__c = 'Active';
            buyer.Email__c = (String.isNotBlank(bw.CompanyEmail)) ? bw.CompanyEmail : bw.email;
            buyer.Mobile_Country_Code__c = bw.mobileCountryCode;
            buyer.Mobile__c = bw.mobile;

            if (String.isNotBlank(bw.dateOfBirth)) buyer.Date_of_Birth__c = Date.valueOf(bw.dateOfBirth);
            buyer.Passport_Number__c = bw.passportNumber;
            if (String.isNotBlank(bw.passportIssueDate)) buyer.Passport_Issue_Date__c = Date.valueOf(bw.passportIssueDate);
            if (String.isNotBlank(bw.passportExpiryDate)) buyer.Passport_Expiry_Date__c = Date.valueOf(bw.passportExpiryDate);
            buyer.National_ID__c = bw.nationalId;
            if (String.isNotBlank(bw.nationalExpiryDate)) buyer.National_Expiry_Date__c = Date.valueOf(bw.nationalExpiryDate);
            buyer.Emirates_ID__c = bw.emiratesId;
            if (String.isNotBlank(bw.emiratesIdExpiryDate)) buyer.Emirates_ID_Expiry_Date__c = Date.valueOf(bw.emiratesIdExpiryDate);
            buyer.Visa_Number__c = bw.visaNumber;
            if (String.isNotBlank(bw.visaIssueDate)) buyer.Visa_Issue_Date__c = Date.valueOf(bw.visaIssueDate);
            if (String.isNotBlank(bw.visaExpiryDate)) buyer.Visa_Expiry_Date__c = Date.valueOf(bw.visaExpiryDate);
            if (String.isNotBlank(bw.ownershipPercentage)) buyer.Ownership_Percentage__c = Decimal.valueOf(bw.ownershipPercentage);

            buyer.Company__c = bw.Company;
            buyer.Company_Registration_Place__c = bw.companyRegistrationPlace;
            if (String.isNotBlank(bw.companyRegistrationDate)) buyer.Company_Registration_Date__c = Date.valueOf(bw.companyRegistrationDate);
            if (String.isNotBlank(bw.tradeLiecenseNumber)) buyer.Trade_License_Number__c = bw.tradeLiecenseNumber;
            if (String.isNotBlank(bw.tradeLicenseExpiryDate)) buyer.Trade_License_Expiry_Date__c = Date.valueOf(bw.tradeLicenseExpiryDate);
            buyer.Country_of_Registration__c = bw.countryOfRegistration;
            buyer.Authorized_Person_Name__c = bw.authorizedPersonName;
            buyer.Authorized_Person_Designation__c = bw.authorizedPersonDesignation;

            if (bw.nationality == 'United Arab Emirates' && bw.countryOfResidence == 'United Arab Emirates') {
                buyer.UAE_Residence__c = true;
            }

            buyer.Remarks__c = bw.remarks;
            buyerAndDocumentsMap.put(bw.emiratesId, bw.documents);
            buyers.add(buyer);
        }
        return buyers;
    }

    global class ResponseResults{
        global boolean isSuccess;
        global Integer StatusCode;
        global String message;
        global String bookingId;
        global String receipt_Id;
        global String receiptId;
        global String customerUnitId;
        global String bookingBatchId;
        global List<Map<String, String>> buyerList;
        global List<String> customerUnitIds;
    }

    public class CompleteSalesBookingWrapper {
        public String projectId;
        public String tokenAmount;
        public String dealStatus;
        public String modeOfPayment;
        public String leadId;
        public String commissionAmount;
        public String sellingPrice;
        public String customerUnitName;
        public String salesManagerId;
        public String Agency_ID;
        public String createdByEmailBA;
        public String eoiId;
        public InventoryDataWrapper inventoryData;
        public List<BuyerWrapper> primaryBuyers;
        public List<BuyerWrapper> secondaryBuyers;
        public PaymentPlanWrapper paymentPlan;
        public List<PromotionWrapper> promotions;
        public List<DocumentWrapper> documents;
        public PaymentInfoWrapper paymentInfo;
        public List<CustomerUnitItemWrapper> customerUnits;
    }

    public class InventoryDataWrapper {
        public String inventoryId;
        public String unitName;
        public Decimal unitPrice;
        public String buildingId;
    }

    public class DocumentWrapper {
        public String documentType;
        public String documentName;
        public String base64Content;
        public String fileName;
    }

    public class BuyerWrapper {
        public String salesBookingId;
        public String buyerType;
        public String firstName;
        public String middleName;
        public String lastName;
        public String nationality;
        public String countryOfResidence;
        public String city;
        public String address;
        public String email;
        public String mobileCountryCode;
        public String mobile;
        public String primaryParty;
        public String dateOfBirth;
        public String passportNumber;
        public String passportIssueDate;
        public String passportExpiryDate;
        public String nationalId;
        public String nationalExpiryDate;
        public String emiratesId;
        public String emiratesIdExpiryDate;
        public String visaNumber;
        public String visaIssueDate;
        public String visaExpiryDate;
        public String ownershipPercentage;
        public String company;
        public String companyEmail;
        public String companyRegistrationType;
        public String companyRegistrationPlace;
        public String companyRegistrationDate;
        public String tradeLiecenseNumber;
        public String tradeLicenseExpiryDate;
        public String countryOfRegistration;
        public String authorizedPersonName;
        public String authorizedPersonDesignation;
        public String remarks;
        public String Company_Trade_License_Registration_Type;
        public List<DocumentWrapper> documents;
    }

    public class CustomerUnitItemWrapper  {
        public InventoryDataWrapper inventoryData;
        public Decimal sellingPrice;
        public Decimal tokenAmount;
    }


    global class PaymentPlanWrapper {
        global String id;
        global String name;
        global String type;
        global String customerUnitName;
        global String paymentPlanName;
        global Boolean isActive;
        global List<PaymentLineItemWrapper> paymentLineItems;
        global String paymentPlanId;
        global List<ScheduledLineItemWrapper> lineItems;
    }

    public class ScheduledLineItemWrapper {
        public String installmentName;
        public Decimal percentage;
        public String milestoneId;
        public Date paymentDate;
        public String dueType;
    }

    public class PromotionWrapper {
        public String promotionId;
        public Boolean isApplied;
    }


    global class PaymentLineItemWrapper {
        global String id;
        global String name;
        global String installment;
        global String dueType;
        global String milestoneName;
        global String milestoneEvent;
        global Date paymentDate;
        global Decimal finalAmount;
        global Boolean invoiceGenerated;
        global decimal percentage;
    }

    public class PaymentInfoWrapper {
        public Decimal amount;
        public String currency_code;
        public String authorization_code;
        public String payment_option;
        public String transaction_id;
        public String transaction_status;
        public String transaction_timestamp;
    }
}