/********************************************************************************************************************************************************************************************************************
 * Ver      Date            Author              Description
 * 1.0      02-Feb-2026     Shafeen             25056 - Fix for Payment Date not populating on Booking creation
 *********************************************************************************************************************************************************************************************************************/
@RestResource(urlMapping ='/api/SalesBookingAPI/*')
global class SalesBookingAPI {
	private static Map<String, List<SalesBookingAPI.DocumentWrapper>> buyerAndDocumentsMap = new Map<String, List<SalesBookingAPI.DocumentWrapper>>();
    @HttpPost
    global static ResponseResults handlePostRequests(){

        ResponseResults returnResponse = new ResponseResults();
        RestRequest req = RestContext.request;
        String path = req.requestURI;
        String requestType = req.params.get('requestType');

        try {
            if(path.endsWith('/CreateSalesBooking')){
                returnResponse = createSalesBooking();
            } else if(path.endsWith('/PaymentForSalesBooking')){
                returnResponse = createPaymentreceiptForBookings();
            } else if(path.endsWith('/CreateCustomerUnit')){
                returnResponse = createCustomerUnit();
            } else if(path.endsWith('/CreateCompleteSalesBooking')){
                returnResponse = createCompleteSalesBooking();
            }
        } catch(Exception e) {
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

            Map<String, Object> inventoryValidation = validateAndProcessInventory(wrapper.inventoryData);
            if(!(Boolean)inventoryValidation.get('isValid')){
                returnResponse.message = (String)inventoryValidation.get('errorMessage');
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }

            // Creating Sales Booking with all required fields
            Sales_Booking__c booking = createEnhancedSalesBooking(wrapper, bookingBatch.Id);
            insert booking;

            if (wrapper.eoiId != null && String.isNotBlank(wrapper.eoiId)) {
                updateEOIStatusToAllocated(wrapper.eoiId);
            }

            // Call to method for updating the lead status to closed won - Amar Mishra
            if (wrapper.leadId != null && String.isNotBlank(wrapper.leadId)) {
                updateLeadStatusToClosedWon(wrapper.leadId);
            }

            // Creating Buyers
            List<Buyer__c> buyers = new List<Buyer__c>();
            if (wrapper.primaryBuyers != null) {
                buyers.addAll(processBuyers(wrapper.primaryBuyers, booking.Id, true));
            }
            if (wrapper.secondaryBuyers != null) {
                buyers.addAll(processBuyers(wrapper.secondaryBuyers, booking.Id, false));
            }
            if(!buyers.isEmpty()) insert buyers;
            //changes for storing the attachment and attaching it into the primary buyer record
            Id primaryBuyerId;
            if (!buyers.isEmpty()) {
                primaryBuyerId = buyers[0].Id;
            }
           	Map<Id, String> buyerIdAndEmiratesId = new Map<Id, String>();
            for(Buyer__c buyer: buyers) {
                buyerIdAndEmiratesId.put(buyer.Id, String.valueOf(buyer.Emirates_ID__c));
            }

            if(!buyerAndDocumentsMap.isEmpty()) {
                for(Id buyerId : buyerIdAndEmiratesId.keySet()) {
                    String EmiratesId = buyerIdAndEmiratesId.get(buyerId);
                    if(buyerAndDocumentsMap.containsKey(EmiratesId) &&
                       !buyerAndDocumentsMap.get(EmiratesId).isEmpty()) {
                        createDocumentsForBuyers(buyerAndDocumentsMap.get(EmiratesId), buyerId);
                    }
                }
            }

            // Creating  Customer Unit - Amar Mishra
            Customer_Unit__c customerUnit = createEnhancedCustomerUnit(wrapper, booking.Id);
            insert customerUnit;
            //call to applyDefaultDiscountToCustomerUnit method
            if (wrapper.paymentPlan != null && !String.isBlank(wrapper.paymentPlan.paymentPlanId)) {
                applyDefaultDiscountToCustomerUnit(customerUnit.Id, wrapper.paymentPlan.paymentPlanId);
            }

            //Populating customer unit other charges from Project - Added by Amar
            createCustomerUnitOtherCharges(wrapper.projectId, customerUnit.Id, booking.Id); //new method for adding of customer unit other charges

            // Update Sales Booking with Customer Unit reference
            booking.Customer_Unit_Id__c = customerUnit.Id;
            update booking;

            Decimal totalTokenAmount = 0;
            List<Customer_Unit__c> relatedUnits = [SELECT Token_Amount__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id];
            for (Customer_Unit__c cu : relatedUnits) {
                if (cu.Token_Amount__c != null) {
                    totalTokenAmount += cu.Token_Amount__c;
                }
            }
            booking = [SELECT Id, Total_Token_Amount_Paid_Number__c, Mode_of_Payment__c FROM Sales_Booking__c WHERE Id = :booking.Id LIMIT 1];
            if (booking.Mode_of_Payment__c == 'E-Portal') {
                booking.Total_Token_Amount_Paid_Number__c = totalTokenAmount;
            }else{
                booking.Total_Token_Amount_Paid_Number__c = null;
            }
            update booking;

            // Create Payment Plan and Scheduled Line Items
            if(wrapper.paymentPlan != null){
                createPaymentPlanAndLineItems(wrapper.paymentPlan, customerUnit.Id, booking.Id, wrapper.inventoryData.inventoryId);
            }

            // Apply Promotions if any
            if(wrapper.promotions != null && !wrapper.promotions.isEmpty()){
                applyPromotions(wrapper.promotions, customerUnit.Id, booking.Id);
            }

            // Create Documents if provided
            if(wrapper.documents != null && !wrapper.documents.isEmpty()){
                createDocuments(wrapper.documents, booking.Id,  primaryBuyerId);
            }

            // Create Receipt if payment info provided
            if(wrapper.paymentInfo != null){
            }

            update bookingBatch;
            //Deepak's changes 06-Nov
            if(customerUnit.Id != null) {
                Set<Id> recordIdSet = new Set<Id> {customerUnit.Id};
                CreateDrawloopDoc.createDoc(recordIdSet, '', '', '', 'URRF');
            }

            // Prepare response
            returnResponse.bookingId = booking.Id;
            returnResponse.customerUnitId = customerUnit.Id;
            returnResponse.bookingBatchId = bookingBatch.Id;
            returnResponse.buyerList = prepareBuyerResponse(buyers);
            returnResponse.message = 'Complete Sales Booking Created Successfully';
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

    //Added by Amar - Updating EOI status to allocated, if EOI id is provided in the requestBody
    private static void updateEOIStatusToAllocated(String eoiId) {
        if (String.isBlank(eoiId)) return;
        try {
            EOI__c eoi = new EOI__c(Id = eoiId, Status__c = 'Allocated');
            update eoi;
        } catch (Exception e) {
        }
    }
    //Added By Amar - creation of customer unit other charges on the basis of other charges from the project
    private static void createCustomerUnitOtherCharges(Id projectId, Id customerUnitId, Id salesBookingId) {
        if(projectId == null || customerUnitId == null || salesBookingId == null) return;
		Decimal registrationFees = 0; // Added by Manju
        Decimal sellingPrice = null;
        Customer_Unit__c cu = [ SELECT Selling_Price_Number__c FROM Customer_Unit__c WHERE Id = :customerUnitId LIMIT 1];
        sellingPrice = cu.Selling_Price_Number__c;

        List<Other_Charges__c> projectCharges = [
            SELECT Id, Charges_Name__c, Calculation_Type__c, Rate__c, is_VAT_Applicable__c, VAT_Percentage__c, Discount__c,
            Immediate_Registration_fees__c, Price_Number__c FROM Other_Charges__c WHERE Project__c = :projectId];

        List<Customer_Unit_Other_Charges__c> cuOtherCharges = new List<Customer_Unit_Other_Charges__c>();
        for (Other_Charges__c charge : projectCharges) {
            Customer_Unit_Other_Charges__c cuCharge = new Customer_Unit_Other_Charges__c(
                Customer_Unit__c = customerUnitId,
                Sales_Booking__c = salesBookingId,
                Other_Charge__c = charge.Id,
                Charges_Name__c = charge.Charges_Name__c,
                Immediate_Registration_fees__c = charge.Immediate_Registration_fees__c,
                Amount__c = charge.Price_Number__c,
                VAT_Rate__c = charge.VAT_Percentage__c
            );
            if (charge.Charges_Name__c != null && charge.Charges_Name__c.equalsIgnoreCase('Administration Fees')) {
                cuCharge.Type__c = 'Amount';
            } else if (charge.Charges_Name__c != null && charge.Charges_Name__c.equalsIgnoreCase('Registration Fees')) {
                cuCharge.Type__c = 'Percentage';
                cuCharge.Rate__c = charge.Rate__c;
                cuCharge.Amount__c = sellingPrice != null ? sellingPrice * 0.04 : null;
                registrationFees = (charge.Immediate_Registration_fees__c != null ? charge.Immediate_Registration_fees__c : 0)
                    				+ (cuCharge.Amount__c != null ? cuCharge.Amount__c : 0); // Added by Manju
            }
            cuOtherCharges.add(cuCharge);
        }
        if (!cuOtherCharges.isEmpty()) {
            insert cuOtherCharges;
        }
        
        // Added by Manju
        if(registrationFees > 0 && customerUnitId != null) {
            cu.Registration_Fees_Number__c = registrationFees;
            database.update(new List<Customer_Unit__c>{cu}, false);
        }
    }

    //Method for updating the lead status to closed won if the leadId is provided while Sales booking creation
    private static void updateLeadStatusToClosedWon(String leadId){
        if (String.isBlank(leadId)) return;
        try {
            Lead objLead = new Lead(Id = leadId, Status = 'Closed Won');
            update objLead;
        }catch(Exception e){
        }
    }

    // Added by Manju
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


    // Helper method to create booking batch
    private static Booking_Batch__c createBookingBatch(CompleteSalesBookingWrapper wrapper){
        Booking_Batch__c batch = new Booking_Batch__c();
        return batch;
    }

    // Helper method to validate inventory
    private static Map<String, Object> validateAndProcessInventory(InventoryDataWrapper inventoryData){
        Map<String, Object> result = new Map<String, Object>();

        try{
            List<Inventory__c> inventoryRecords = [
                SELECT Id, Unit_Name__c, Inventory_Status__c,Unit_Price_Number__c, Project__c,Building__c
                FROM Inventory__c
                WHERE Id = :inventoryData.inventoryId
                LIMIT 1
                /*FOR UPDATE*/ // added by Manju - Removing it since the row lock feature has been implemented at the front end level itself
            ];

            if(inventoryRecords.isEmpty()){
                result.put('isValid', false);
                result.put('errorMessage', 'Inventory record not found');
                return result;
            }

            Inventory__c inventory = inventoryRecords[0];

            // Check if inventory is available
            if(inventory.Inventory_Status__c != 'Available' && inventory.Inventory_Status__c != 'Assigned' && !test.isRunningTest()){
                result.put('isValid', false);
                result.put('errorMessage', 'Inventory is not available for booking. Current status: ' + inventory.Inventory_Status__c);
                return result;
            }

            result.put('isValid', true);
            result.put('inventory', inventory);
            inventoryRecords[0].Inventory_Status__c = 'Sold';
            update inventoryRecords[0]; // added by Manju

        }catch(Exception e){
            result.put('isValid', false);
            result.put('errorMessage', 'Error validating inventory: ' + e.getMessage());
        }

        return result;
    }

    // Enhanced Sales Booking creation - Amar Mishra
    private static Sales_Booking__c createEnhancedSalesBooking(CompleteSalesBookingWrapper wrapper, Id bookingBatchId){
        Sales_Booking__c booking = new Sales_Booking__c();

        // Basic fields from wrapper
        if (wrapper.projectId != null) booking.Project__c = wrapper.projectId;
        if (wrapper.modeOfPayment != null) booking.Mode_of_Payment__c = wrapper.modeOfPayment;
        if (wrapper.modeOfPayment != null && wrapper.modeOfPayment == 'E-Portal') {
            Decimal tokenAmount = null;
            if (wrapper.inventoryData != null && wrapper.inventoryData.inventoryId != null) {
                List<Inventory__c> invList = [
                    SELECT Token_Amount_Number__c
                    FROM Inventory__c
                    WHERE Id = :wrapper.inventoryData.inventoryId
                    LIMIT 1
                ];
                if (!invList.isEmpty()) {
                    tokenAmount = invList[0].Token_Amount_Number__c;
                }
            }
            booking.Total_Token_Amount_Paid_Number__c = tokenAmount;
        } else {
            booking.Total_Token_Amount_Paid_Number__c = null;
        }

        //below lines added by Debayan 24 07
        if (wrapper.dealStatus != null) booking.Deal_Status__c = wrapper.dealStatus;

        if (wrapper.leadId != null) booking.Lead__c = wrapper.leadId;
        if(wrapper.eoiId != null && String.isNotBlank(wrapper.eoiId))booking.EOI__c = wrapper.eoiId;
        if (wrapper.inventoryData?.inventoryId != null) booking.Inventory__c = wrapper.inventoryData.inventoryId;
        if (wrapper.commissionAmount != null) booking.Commission_Amount__c = Decimal.valueOf(wrapper.commissionAmount);
        if (wrapper.salesManagerId != null) booking.Sales_Manager__c = wrapper.salesManagerId;
        if (wrapper.Agency_ID != null) booking.Agency__c = wrapper.Agency_ID;
        if (wrapper.eoiId != null) booking.EOI__c = wrapper.eoiId;
        if (wrapper.createdByEmailBA != null) booking.Created_By_App_Email__c = wrapper.createdByEmailBA;
        if (wrapper.createdByEmailBA != null) booking.Agent_Email__c = wrapper.createdByEmailBA;

        // Additional fields from bulk controller
        booking.Deal_Status__c = 'URRF Sent';
        booking.Deal_Type__c = 'Indirect Sale';

        //setting salesExecutive
        if (wrapper.salesExecutiveName != null) {
            Id execId = getUserIdByName(wrapper.salesExecutiveName);
            if (execId != null){
                booking.Sales_Executive_1__c = execId;
                booking.OwnerId = execId;
            }
        }
        //setting sales Manager
        if (wrapper.salesManagerName != null) {
            Id mgrId = getUserIdByName(wrapper.salesManagerName);
            if (mgrId != null) booking.Sales_Manager__c = mgrId;
        }
        // setting Head of sales
        if (wrapper.headOfSalesName != null) {
            Id headId = getUserIdByName(wrapper.headOfSalesName);
            if (headId != null) booking.Head_of_Sales__c = headId;
        }
        booking.Deal_Submission_Date__c = System.today();
        booking.Booking_Batch__c = bookingBatchId;

        // Set inventory details
        if(wrapper.inventoryData?.inventoryId != null) {
            List<Inventory__c> inventoryRecords = [
                SELECT Id, Unit_Name__c, Unit_Price_Number__c, Building__c,Project__c
                FROM Inventory__c
                WHERE Id = :wrapper.inventoryData.inventoryId
            ];
            if(!inventoryRecords.isEmpty()) {
                booking.List_of_Units__c = inventoryRecords[0].Unit_Name__c;

                if(wrapper.sellingPrice == null && inventoryRecords[0].Unit_Price_Number__c != null){
                }
            }
        }
        return booking;
    }

    // Enhanced Customer Unit creation
    private static Customer_Unit__c createEnhancedCustomerUnit(CompleteSalesBookingWrapper wrapper, Id bookingId){
        Customer_Unit__c customerUnit = new Customer_Unit__c();
        customerUnit.Sales_Booking__c = bookingId;
        customerUnit.Inventory__c = wrapper.inventoryData.inventoryId;

        List<Inventory__c> inventoryRecords = [
            SELECT Unit_Name__c, Project__c, Token_Amount__c,Building__c, Unit_Selling_Price__c,Unit_Type__c,
            	Unit_Price_Number__c, Topology__c, Gross_Area__c, Usage_Type__c // Added by Manju
            FROM Inventory__c WHERE Id = :wrapper.inventoryData.inventoryId
        ];
        if(!inventoryRecords.isEmpty()){
            Inventory__c inventory = inventoryRecords[0];

            // Set name
            if(wrapper.customerUnitName != null){
                customerUnit.Name = wrapper.customerUnitName;
            } else {
                customerUnit.Name = inventory.Unit_Name__c;
            }

            // Set project and building
            if(inventory.Project__c != null) {
                customerUnit.Project__c = inventory.Project__c;
            }
            if(inventory.Building__c != null) {
                customerUnit.Building__c = inventory.Building__c;
            }
            customerUnit.UnitType__c = inventory.Unit_Type__c;

            // Set selling price
            Decimal sellingPrice = 0;
            if(wrapper.sellingPrice != null && wrapper.sellingPrice != '') {
                sellingPrice = Decimal.valueOf(wrapper.sellingPrice);
            } else if(inventory.Unit_Selling_Price__c != null) {
                sellingPrice = inventory.Unit_Selling_Price__c;
            } else if(inventory.Unit_Price_Number__c != null) {
                sellingPrice = inventory.Unit_Price_Number__c;
            }
            customerUnit.Selling_Price_Number__c = sellingPrice;
            customerUnit.Net_Amount_Number__c = sellingPrice;
            if(inventory.Unit_Price_Number__c != null){
                customerUnit.Unit_Price_Number__c = inventory.Unit_Price_Number__c;
            }

            // VAT logic based on Topology__c
            String topology = inventory.Topology__c;
            Decimal vatRate = 0;
            Decimal vatAmount = 0;
            if (topology == 'Studio' || topology == '1 Bedroom' || topology == '2 Bedroom' ||
                topology == '3 Bedroom' || topology == '4 Bedroom' || topology == 'Penthouse'){
                vatRate = 0;
                vatAmount = 0;
            } else if(topology == 'Retail' || topology == 'Commercial Office'){
                vatRate = 5;
                vatAmount = (sellingPrice != null ? (sellingPrice * 0.05) : 0);
            } else {
                vatRate = 0;
                vatAmount = 0;
            }
            customerUnit.VAT_Rate__c = vatRate;
            customerUnit.VAT_Amount__c = vatAmount;
            customerUnit.Token_Amount__c = inventory.Token_Amount__c;
            customerUnit.Token_Amount_Number__c = inventory.Token_Amount__c;
            customerUnit.Gross_Area_Sq_Ft__c = inventory.Gross_Area__c; // Added by Manju
            customerUnit.VAT_Usages_Type__c = inventory.Usage_Type__c; // Added by Manju
        }
        customerUnit.Status__c = 'Under Verification';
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

    // Updated createPaymentPlanAndLineItems method
    private static void createPaymentPlanAndLineItems(PaymentPlanWrapper paymentPlan, Id customerUnitId, Id bookingId,String inventoryId) {
        try {
            if (paymentPlan == null || String.isBlank(paymentPlan.paymentPlanId)) {
                return;
            }

            // Fetch the Payment Plan record
            List<Payment_Plan__c> existingPlans = [
                SELECT Id, X100_With_ROI__c FROM Payment_Plan__c
                WHERE Id = :paymentPlan.paymentPlanId LIMIT 1
            ];

            if (existingPlans.isEmpty()) {
                return;
            }
            //changes for DLD payment plan addition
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


            // Create Selected Payment Plan record for normal payment Plan
            Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
                Sales_Booking__c = bookingId,
                Customer_Unit__c = customerUnitId,
                Payment_Plan__c = paymentPlan.paymentPlanId,
                Is_Active__c = true,
                Version__c = 1,
                Plan_With_ROI__c = existingPlans[0].X100_With_ROI__c
            );
            insert spp;
            // Create payment line items for normal plan (include down payment)
            createPaymentLineItemsForPlan(spp, customerUnitId, bookingId, false);

            if (dldPaymentPlanId != null) {
                List<Payment_Plan__c> dldPlans = [SELECT Id, X100_With_ROI__c FROM Payment_Plan__c WHERE Id = :dldPaymentPlanId LIMIT 1];
                if (!dldPlans.isEmpty()) {
                    Selected_Payment_Plan__c sppDLD = new Selected_Payment_Plan__c(Sales_Booking__c = bookingId,
                        Customer_Unit__c = customerUnitId,Payment_Plan__c = dldPaymentPlanId, Is_Active__c = false, Version__c = 1,Plan_With_ROI__c = dldPlans[0].X100_With_ROI__c);
                        insert sppDLD;
                        //creating payment Line items for DLD
                        createPaymentLineItemsForPlan(sppDLD, customerUnitId, bookingId, true);
                }
            }
            // Query milestone metadata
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

            // Create Aggregated Payment Line Items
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

            // Create Payment Line Items
            List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();

            Customer_Unit__c unit = [SELECT Selling_Price_Number__c, VAT_Rate__c FROM Customer_Unit__c WHERE Id = :customerUnitId LIMIT 1];
            Decimal unitPrice = unit.Selling_Price_Number__c;
            Decimal vatRate = unit.VAT_Rate__c;

            // Update down payment amount on Customer Unit if applicable
            if (paymentPlan.lineItems != null && !paymentPlan.lineItems.isEmpty()) {
                Decimal downPaymentAmount = 0;
                for (ScheduledLineItemWrapper item : paymentPlan.lineItems) {
                    if (item.installmentName.containsIgnoreCase('Down Payment') ||
                        item.installmentName.containsIgnoreCase('Booking') ||
                        item.installmentName == '1') {
                        downPaymentAmount = (unitPrice * item.percentage / 100);
                        Customer_Unit__c cuToUpdate = new Customer_Unit__c(
                            Id = customerUnitId,
                            Down_payment_amount__c = downPaymentAmount
                        );
                        update cuToUpdate;
                        break;
                    }
                }
            }

        } catch (Exception e) {
        }
    }

    private static void createPaymentLineItemsForPlan(Selected_Payment_Plan__c spp, Id customerUnitId, Id bookingId, Boolean skipDownPayment){
        try {
            // Querying milestone metadata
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

            Customer_Unit__c unit = [SELECT Selling_Price_Number__c, VAT_Rate__c FROM Customer_Unit__c WHERE Id = :customerUnitId LIMIT 1];
            Decimal unitPrice = unit.Selling_Price_Number__c != null ? unit.Selling_Price_Number__c : 0;
            Decimal vatRate = unit.VAT_Rate__c != null ? unit.VAT_Rate__c : 0;

            //Fetching Payment Plan with schedules
            List<Payment_Plan__c> paymentPlanRecord = [SELECT Id, (SELECT Id, Payment_Milestone__c, Due_Type__c,Payment_Milestone__r.Months__c, Installment__c, Percent__c, Date__c FROM Payment_Schedules__r) FROM Payment_Plan__c WHERE Id = :spp.Payment_Plan__c];
            if(paymentPlanRecord != null && !paymentPlanRecord[0].Payment_Schedules__r.isEmpty()){
                List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();
                for(Payment_Schedule__c ps : paymentPlanRecord[0].Payment_Schedules__r){
                    //Skip down payment line items if flag is true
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
                    if(pli.Installment__c != 'On Completion'){
                        pli.Payment_Date__c =  getdatefromMonth(ps?.Payment_Milestone__r?.Months__c);
                    }
                    paymentLineItems.add(pli);
                }
                insert paymentLineItems;
                //Updating down payment amount on customer unit only if not skipping
                if(!skipDownPayment){
                    List<Payment_Line_Item__c> downPayments = [SELECT Percent__c FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c = :spp.Id AND (Installment__c LIKE '%Down Payment%' OR Installment__c LIKE '%Booking%' OR Installment__c = '1') LIMIT 1];
                    if (!downPayments.isEmpty()) {
                        Decimal downPaymentAmount = (unitPrice * downPayments[0].Percent__c / 100);
                        Customer_Unit__c cuToUpdate = new Customer_Unit__c(Id = customerUnitId, Down_payment_amount__c = downPaymentAmount);
                        Update cuToUpdate;
                    }
                }

            }
            }catch(Exception e){
            }
    }

    public static Date getdatefromMonth(Decimal months) {
        if (months == null || months == 0){ return System.today(); }
        return System.today().addMonths(months.intValue());
    }

    //helper method for the creation of applied discount records, and associating it with customer unit - Amar Mishra
    private static void applyDefaultDiscountToCustomerUnit(Id customerUnitId, String paymentPlanId) {
        if (customerUnitId == null || String.isBlank(paymentPlanId)) return;

        // Query for the default eligible discount for the provided payment plan
        List<Eligible_Discount__c> defaultDiscount = [SELECT Id,Total_Discount_Percent__c FROM Eligible_Discount__c WHERE Payment_Plan__c = :paymentPlanId LIMIT 1];
        if (defaultDiscount == null || defaultDiscount.isEmpty() || defaultDiscount.size() == 0) return;
        Customer_Unit__c cu = [SELECT Unit_Price_Number__c FROM Customer_Unit__c WHERE Id = :customerUnitId LIMIT 1];
        Applied_Discount__c applied = new Applied_Discount__c(Customer_Unit__c = customerUnitId, Eligible_Discount__c = defaultDiscount[0].Id);
        insert applied;
        Decimal discountPercent = defaultDiscount[0].Total_Discount_Percent__c != null ? defaultDiscount[0].Total_Discount_Percent__c : 0;
        Decimal unitPrice = cu.Unit_Price_Number__c != null ? cu.Unit_Price_Number__c : 0;
        Decimal discountAmount = (unitPrice * discountPercent) / 100;
        Customer_Unit__c cuUpdate = new Customer_Unit__c(
            Id = customerUnitId,
            Discount__c = discountPercent,
            Discount_Amount_Number__c = discountAmount
        );
        update cuUpdate;
    }



    // Apply promotions
    private static void applyPromotions(List<PromotionWrapper> promotions, Id customerUnitId, Id bookingId){
        try{
            List<Promotion_Offered__c> promotionsToInsert = new List<Promotion_Offered__c>();

            for(PromotionWrapper promoWrapper : promotions){
                if(promoWrapper.isApplied){
                    Promotion_Offered__c promoOffered = new Promotion_Offered__c();
                    promoOffered.Promotion__c = promoWrapper.promotionId;
                    promoOffered.Customer_Unit__c = customerUnitId;
                    promoOffered.Sales_Booking__c = bookingId;
                    promotionsToInsert.add(promoOffered);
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
    
    // Prepare buyer response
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
    
    //Insert Buyers and SalesBoking - ORIGINAL METHOD
    public static ResponseResults createSalesBooking(){
        ResponseResults returnResponse = new ResponseResults();
        List<Buyer__c> buyerListToInsert = new List<Buyer__c>();
        List<Sales_Booking__c> bookingListToInsert = new List<Sales_Booking__c>();
        List<Map<String, String>> insertedBuyerIdEmialMap = new List<Map<String, String>>();
        
        try{
            RestRequest req = RestContext.request;
            if (req == null || req.requestBody == null){
                returnResponse.message = 'Request body is empty';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }
            String requestBodyStr = req.requestBody.toString();
            SalesBookingWrapper wrapper;
            try{
                wrapper = (SalesBookingWrapper) System.JSON.deserialize(requestBodyStr, SalesBookingWrapper.class);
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
            }else{
                // add Salesbokking

                Sales_Booking__c booking = new Sales_Booking__c();
                if (wrapper.projectId != null && String.isNotBlank(wrapper.projectId)) booking.Project__c = wrapper.projectId;
                if (wrapper.tokenAmount != null && String.isNotBlank(wrapper.tokenAmount)) booking.Total_Token_Amount_Paid_Number__c = Decimal.valueOf(wrapper.tokenAmount);
                if (wrapper.dealStatus != null) booking.Deal_Status__c = wrapper.dealStatus;
                if (wrapper.modeOfPayment != null) booking.Mode_of_Payment__c = wrapper.modeOfPayment;
                if (wrapper.leadId != null && String.isNotBlank(wrapper.leadId)) booking.Lead__c = wrapper.leadId;
                if (wrapper.InventoryId != null && String.isNotBlank(wrapper.InventoryId))booking.Inventory__c = wrapper.InventoryId;
                if (wrapper.commmissionAmount != null && String.isNotBlank(wrapper.commmissionAmount)) booking.Commission_Amount__c = Decimal.valueOf(wrapper.commmissionAmount);
                if (wrapper.salesManagerId != null && String.isNotBlank(wrapper.salesManagerId)) booking.Sales_Manager__c = wrapper.salesManagerId;
                if (wrapper.agencyId != null && String.isNotBlank(wrapper.agencyId)) booking.Agency__c = wrapper.agencyId;
                if (wrapper.createdByEmailBA != null && String.isNotBlank(wrapper.createdByEmailBA)){
                    booking.Created_By_App_Email__c = wrapper.createdByEmailBA;
                }
                if(!String.isEmpty(wrapper.InventoryId)) {
                    List<Inventory__c> inventoryRecords = [Select Id,Unit_Name__c,Unit_Price_Number__c FROM Inventory__c where Id =: wrapper.InventoryId];
                    if(inventoryRecords.size() > 0) {
                        booking.List_of_Units__c = inventoryRecords[0].Unit_Name__c;
                    }
                }
                booking.Deal_Status__c = 	'URRF Sent';
                booking.Deal_Type__c =  'Indirect Sale';
                booking.Sales_Executive_1__c = UserInfo.getUserId();
                booking.Deal_Submission_Date__c = system.today();

                bookingListToInsert.add(booking);

                try{
                    insert bookingListToInsert;
                    if (!bookingListToInsert.isEmpty()) {
                        Id bookingId = bookingListToInsert[0].Id;

                        if (wrapper.primaryBuyers != null) {
                            buyerListToInsert.addAll(processBuyers(wrapper.primaryBuyers, bookingId, true));
                        }
                        if (wrapper.secondaryBuyers != null) {
                            buyerListToInsert.addAll(processBuyers(wrapper.secondaryBuyers, bookingId, false));
                        }
                        if(!buyerListToInsert.isEmpty()) insert buyerListToInsert;
                        List<Map<String, String>> insertedBuyersList = new List<Map<String, String>>();
                        for (Buyer__c partner : buyerListToInsert) {
                            insertedBuyersList.add(new Map<String, String>{
                                'Id' => String.valueOf(partner.Id),
                                    'Email' => partner.Email__c,
                                    'isPrimary' => String.valueOf(partner.Primary_Party__c)
                                    });
                        }
                        returnResponse.buyerList = insertedBuyersList;
                    }
                    returnResponse.bookingId        = bookingListToInsert[0].Id;
                    returnResponse.message          = 'SalesBooking Created Successfully';
                    returnResponse.isSuccess        = true;
                    returnResponse.statusCode       = 200 ;

                }catch(DmlException dmlEx){
                    returnResponse.message = 'Request body is empty or invalid'+ dmlEx.getMessage();
                    returnResponse.statusCode = 400;
                    returnResponse.isSuccess = false;
                }
                return returnResponse;
            }
        }catch(Exception e){
            returnResponse.isSuccess = false;
            returnResponse.message = 'Failure: ' + e.getMessage();
            returnResponse.statusCode = 400;
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }

        return returnResponse;
    }

    //Method to create customer unit - ORIGINAL METHOD
    public static ResponseResults createCustomerUnit() {
        ResponseResults returnResponse = new ResponseResults();
        try{
            RestRequest req = RestContext.request;
            if (req == null || req.requestBody == null) {
                returnResponse.message = 'Request body is empty';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }
            String requestBodyStr = req.requestBody.toString();
            CustomerUnitWrapper wrapper;
            try{
                wrapper = (CustomerUnitWrapper) System.JSON.deserialize(requestBodyStr,CustomerUnitWrapper.class);
            }catch(Exception e){
                returnResponse.message = 'Invalid JSON format: ' + e.getMessage();
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }
            if (wrapper == null) {
                returnResponse.message = 'Deserialized request is null';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }
            if (String.isBlank(wrapper.salesBookingId) || String.isBlank(wrapper.inventoryId)){
                returnResponse.message = 'Missing required fields: salesBookingId or inventoryId';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }
            Customer_Unit__c customerUnit = new Customer_Unit__c();
            customerUnit.Sales_Booking__c = wrapper.salesBookingId;
            customerUnit.Inventory__c = wrapper.inventoryId;
            if (wrapper.customerUnitName != null) {
                customerUnit.Name = wrapper.customerUnitName;
            }
            //other required field mappings here
            insert customerUnit;
            returnResponse.message = 'Customer Unit created successfully';
            returnResponse.statusCode = 200;
            returnResponse.isSuccess = true;
            returnResponse.customerUnitId = customerUnit.Id;
        }catch(Exception e){
            returnResponse.message = 'Failure: ' + e.getMessage();
            returnResponse.statusCode = 400;
            returnResponse.isSuccess = false;
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }
        return returnResponse;
    }

    // Added this helper method to handle buyer data - ORIGINAL METHOD
    public static List<Buyer__c> processBuyers(List<SalesBookingAPI.BuyerWrapper> buyerWrappers, Id bookingId, Boolean isPrimary) {
        List<Buyer__c> buyers = new List<Buyer__c>();
        for (SalesBookingAPI.BuyerWrapper bw : buyerWrappers) {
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
            buyer.Country_Code__c = bw.mobileCountryCode;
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

    //Create Receipts for SalesBooking Payment - Amar Mishra
    public static ResponseResults createPaymentreceiptForBookings(){
        ResponseResults returnResponse = new ResponseResults();
        List<Receipt__c> listToInsert = new List<Receipt__c>();

        try {
            RestRequest req = RestContext.request;
            String requestBodyStr = req.requestBody.toString();
            PaymentReceiptWrapper receiptWrapper = (PaymentReceiptWrapper) System.JSON.deserialize(requestBodyStr, PaymentReceiptWrapper.class);

            if (receiptWrapper == null) {
                returnResponse.message = 'Invalid request: Deserialized object is null';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }

            if (String.isBlank(receiptWrapper.salesbookingId)) {
                returnResponse.message = 'Missing required fields: Salesbooking_Id';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }

            List<Buyer__c> buyerList = [SELECT Id, Name FROM Buyer__c WHERE Primary_Party__c = true AND Sales_Booking__c = :receiptWrapper.salesbookingId];
            List<Sales_Booking__c> salesBookings = [
                SELECT Id, Selling_Price__c, Inventory__c, Project__c,Lead__c, EOI__c,Project__r.Operating_Unit__c, Project__r.Operating_Unit__r.Name
                FROM Sales_Booking__c
                WHERE Id = :receiptWrapper.salesbookingId
            ];

            Decimal tokenAmount = null;
            Id projectId = null;
            String leadName;
            String operatingUnitName;
            if (!salesBookings.isEmpty()) {
                Id leadId = salesBookings[0].Lead__c;
                If(leadId != null){
                    List<Lead> leads = [SELECT Name FROM Lead WHERE Id = :leadId LIMIT 1];
                    if(!leads.isEmpty()){
                        leadName = leads[0].Name;
                    }
                }
                //fetching operating unit name from project - Amar Mishra
                if (salesBookings[0].Project__r != null && salesBookings[0].Project__r.Operating_Unit__r != null){
                    operatingUnitName = salesBookings[0].Project__r.Operating_Unit__r.Name;
                }
                projectId = salesBookings[0].Project__c;
                if (salesBookings[0].Inventory__c != null) {
                    List<Inventory__c> invList = [
                        SELECT Token_Amount__c
                        FROM Inventory__c
                        WHERE Id = :salesBookings[0].Inventory__c
                        LIMIT 1
                    ];
                    if (!invList.isEmpty()) {
                        tokenAmount = invList[0].Token_Amount__c;
                    }
                }
            }

            Id customerUnitId = null;
            List<Customer_Unit__c> cuList = [SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__c = :receiptWrapper.salesbookingId LIMIT 1];
            if (!cuList.isEmpty()) {
                customerUnitId = cuList[0].Id;
            }
            //changes for populating operating unit in receipt record - Amar mishra
            Id operatingUnitId;
            if (!salesBookings.isEmpty() && salesBookings[0].Project__r != null) {
                operatingUnitId = salesBookings[0].Project__r.Operating_Unit__c;
            }
            Receipt__c newReceipt = new Receipt__c();
            newReceipt.Customer_Unit__c = customerUnitId;
            newReceipt.Project__c = projectId;
            Id leadId = salesBookings[0].Lead__c;
            Id eoiId = salesBookings[0].EOI__c;
            if (leadId != null) {
                newReceipt.Lead__c = leadId;
            } else if (eoiId != null) {
                newReceipt.EOI__c = eoiId;
            }

            if(tokenAmount != null){
                newReceipt.Receipt_Amount_Number__c = tokenAmount;
            } else {
                newReceipt.Receipt_Amount_Number__c = receiptWrapper.paymentInfo.amount;
            }
            newReceipt.Currency__c = receiptWrapper.paymentInfo.currency_code;
            newReceipt.Operating_Unit__c = operatingUnitId;
            newReceipt.Authorization_Code__c = receiptWrapper.paymentInfo.authorization_code;
            newReceipt.Payment_ReferenceId__c = receiptWrapper.paymentInfo.transaction_id;
            newReceipt.Sales_Booking__c = receiptWrapper.salesbookingId;
            newReceipt.Receipt_Date__c = System.today();
            newReceipt.Receipt_Category__c = 'Token Amount';
            newReceipt.Receipt_Mode__c = 'Auto';
            newReceipt.Depositor_Name__c = (buyerList.isEmpty()) ? null : buyerList[0].Name;

            if (!String.isBlank(receiptWrapper.paymentInfo.payment_option)) {
                newReceipt.Mode_of_Payment__c = receiptWrapper.paymentInfo.payment_option;
            } else {
                newReceipt.Mode_of_Payment__c = 'Credit Card';
            }
            listToInsert.add(newReceipt);

            // Transaction info update
            if(newReceipt.Mode_of_Payment__c == 'Credit Card'){
                if (!String.isBlank(receiptWrapper.paymentInfo.transaction_id) ||
                    !String.isBlank(receiptWrapper.paymentInfo.transaction_status) ||
                    !String.isBlank(receiptWrapper.paymentInfo.transaction_timestamp)){
                        try {
                            Sales_Booking__c salesBookingToUpdate = new Sales_Booking__c(Id = receiptWrapper.salesbookingId);
                            if (!String.isBlank(receiptWrapper.paymentInfo.transaction_id)) {
                                salesBookingToUpdate.Transaction_Id__c = receiptWrapper.paymentInfo.transaction_id;
                            }
                            if (!String.isBlank(receiptWrapper.paymentInfo.transaction_status)) {
                                salesBookingToUpdate.Transaction_Status__c = receiptWrapper.paymentInfo.transaction_status;
                            }
                            if (!String.isBlank(receiptWrapper.paymentInfo.transaction_timestamp)) {
                                try {
                                    salesBookingToUpdate.Transaction_Time_Stamp__c = Datetime.valueOfGmt(receiptWrapper.paymentInfo.transaction_timestamp);
                                }catch(Exception e){
                                }
                            }
                            update salesBookingToUpdate;
                        }catch(Exception e){
                        }
                    }
            }

            // Handling bank transfer attachments
            if(newReceipt.Mode_of_Payment__c == 'Bank Transfer' && receiptWrapper.paymentAttachments != null && !receiptWrapper.paymentAttachments.isEmpty()){
                List<Document__c> documentsToInsert = new List<Document__c>();
                for (AttachmentWrapper att : receiptWrapper.paymentAttachments) {
                    Document__c doc = new Document__c();
                    doc.Sales_Booking__c = receiptWrapper.salesbookingId;
                    if(att.documentType != null){
                        doc.Document_Type__c = att.documentType;
                    }
                    documentsToInsert.add(doc);
                }
                try{
                    insert documentsToInsert;
                }catch(Exception e){
                }
            }

            try {
                insert listToInsert;

                if(!String.isBlank(receiptWrapper.paymentInfo.payment_option) && !String.isEmpty(receiptWrapper.salesbookingId)) {
                    Sales_Booking__c sb = new Sales_Booking__c (Id = receiptWrapper.salesbookingId, Mode_of_Payment__c = receiptWrapper.paymentInfo.payment_option);
                    update sb;
                }

                //handling attachments
                if(listToInsert != null && receiptWrapper.paymentAttachments != null){
                    for(AttachmentWrapper attachment : receiptWrapper.paymentAttachments){
                        AgencyDetailsUpdateHelper.handleAttachments(
                            attachment.base64, attachment.fileName, attachment.documentType,listToInsert[0].Id
                        );
                    }
                }
            } catch (Exception dmlEx) {
                returnResponse.message = 'DML Error: ' + dmlEx.getMessage();
                returnResponse.statusCode = 500;
                returnResponse.isSuccess = false;
                return returnResponse;
            }
            returnResponse.receipt_Id = listToInsert[0].Id;
            returnResponse.message = 'Receipt created successfully';
            returnResponse.statusCode = 200;
            returnResponse.isSuccess = true;

        }catch(Exception e){
            ExceptionLogger.log(e, 'SalesBookingAPI', 'createPaymentreceiptForBookings', null);
            returnResponse.message = 'Error: ' + e.getMessage();
            returnResponse.statusCode = 400;
            returnResponse.isSuccess = false;
        }
        return returnResponse;
    }

    //Helper method to get the user Id by Name
    private static Id getUserIdByName(String userName) {
        if (String.isBlank(userName)){
            return null;
        }
        String cleanName = userName.trim();

        List<User> users = [SELECT Id FROM User WHERE Name = :cleanName LIMIT 2];

        if (users.size() == 1) {
            return users[0].Id;
        } else if (users.size() > 1) {
            return users[0].Id;
        }else{
            users = [SELECT Id, Name FROM User WHERE Name = :cleanName.toLowerCase() LIMIT 2];
            if (users.size() >= 1) {
                return users[0].Id;
            }
        }
        return null;
    }

    // WRAPPER CLASSES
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
    }

    // Enhanced wrapper classes for complete booking
    public class CompleteSalesBookingWrapper {
        public String projectId;
        public String tokenAmount;
        //below 1 field added by Debayan 24 07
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
        public String salesExecutiveName;
        public String salesManagerName;
        public String headOfSalesName;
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

    public class PaymentInfoWrapper {
        public Decimal amount;
        public String currency_code;
        public Double Receipt_Number;
        public String authorization_code;
        public String payment_option;
        public String transaction_id;
        public String transaction_status;
        public String transaction_timestamp;
    }

    // Original wrapper classes
    public class SalesBookingWrapper{
        public String projectId;
        public String tokenAmount;
        //Below fields added by Debayan 24 07
        public String dealStatus;
        public Boolean urrfSent;
        public String modeOfPayment;
        public String leadId;
        public String eoiId;
        public String commmissionAmount;
        public String dealExceptionId;
        public String sellingPrice;
        public String customerUnitId;
        public String InventoryId;
        public String salesManagerId;
        public String salesExecutive1_Id;
        public String agencyavailable;
        public String agencyId;
        public String createdByEmailBA;
        public String agencyEmail;
        List<BuyerWrapper> primaryBuyers;
        List<BuyerWrapper> secondaryBuyers;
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
        public String Company_Trade_License_Registration_Type;// Added by Manju
        public List<DocumentWrapper> documents;// added by Manju
    }

    public class AttachmentWrapper{
        public String base64;
        public String fileName;
        public String documentType;
        public String recordId;
    }

    public class PaymentReceiptWrapper{
        public String salesbookingId;
        public paymentInfo paymentInfo;
        public List<AttachmentWrapper> PaymentAttachments;
    }

    public class paymentInfo{
        public Decimal amount;
        public String authorization_code;
        public Double Receipt_Number;
        public String payment_option;
        public String currency_code;
        public String customer_unit;
        public String transaction_id;
        public String transaction_status;
        public String transaction_timestamp;
    }

    // Wrapper class for Customer Unit creation request
    public class CustomerUnitWrapper {
        public String salesBookingId;
        public String inventoryId;
        public String customerUnitName;
    }

    global class PaymentPlanWrapper {
        //newly added fields for missing payment Plan
        global String id;
        global String name;
        global String type;
        global String customerUnitName;
        global String paymentPlanName;
        global Boolean isActive;
        global List<PaymentLineItemWrapper> paymentLineItems;
        //End of newly added fields for missing payment Plan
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
        global Decimal vatRate;
    }
}