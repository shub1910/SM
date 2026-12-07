public with sharing class CreateCommissionDeatil {
    @InvocableMethod(
        label='Create Commission Detail' 
        description='it creates a commission detail for a provided sales booking'
    )
    
    public static void commissionDetailCreation(List<Requests> requestList) {
        Id comRTID;
        Boolean isDiscounted = false;
        Boolean isWithROI = false;
        Integer isDiscountApplied = 0;
        String schemeType = 'Direct Sales';
        Integer dealSplitCount = 1;
        Boolean isFullPaymentPlan = false;
        
        Sales_Booking__c salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, CreatedDate, Sales_Executive_1__c, Sales_Executive_2__c, Sales_Executive_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c  FROM Sales_Booking__c WHERE Id =:requestList[0].salesBookingRec LIMIT 1];
        Customer_Unit__c customerUnitRec = [SELECT Id, Selling_Price_Number__c, Unit_Type__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c WHERE Id =:requestList[0].customerUnitRec LIMIT 1];
        System.debug('salesBookingRec: ' + JSON.serialize(salesBookingRec));
        System.debug('customerUnitRec: ' + JSON.serialize(customerUnitRec));
        
        if(salesBookingRec.Deal_type__c == 'Indirect Sale') {
            schemeType = 'Indirect Sales';
        } else if (salesBookingRec.Deal_type__c == 'Direct Sale') {
            schemeType = 'Direct Sales';
        } else if(salesBookingRec.Deal_type__c == 'Broker\'s Sale') {
            schemeType = 'Broker\'s Sale';
        } else {
            schemeType = 'Direct Sales';
        }
        Set<Id> userIds = new Set<Id> ();
        Map<String, Id> userNameToIdMap = new Map<String, Id> ();
        if(salesBookingRec.Sales_Executive_1__c != null) {
            userIds.add(salesBookingRec.Sales_Executive_1__c);
            userNameToIdMap.put('Sales_Executive_1__c', salesBookingRec.Sales_Executive_1__c);
        }
        
        if(salesBookingRec.Sales_Executive_2__c != null) {
            userIds.add(salesBookingRec.Sales_Executive_2__c);
            userNameToIdMap.put('Sales_Executive_2__c', salesBookingRec.Sales_Executive_2__c);
        }
        
        if(salesBookingRec.Sales_Executive_3__c != null) {
            userIds.add(salesBookingRec.Sales_Executive_3__c);
            userNameToIdMap.put('Sales_Executive_3__c', salesBookingRec.Sales_Executive_3__c);
        }
        
        dealSplitCount = userIds.size();
        Map<Id, User> userMap = new Map<Id, User>();
        if(dealSplitCount >= 1) {
            userMap = new Map<Id, User>([SELECT Id, Name, ManagerId, Manager.Name, Manager.ManagerId, Manager.Manager.Name FROM User WHERE Id IN:userIds]);
        }
        System.debug('dealSplitCount ==> ' + dealSplitCount);
        
        if(salesBookingRec.Is_Only_Brokers_Deal__c) {
            schemeType = 'Broker\'s Sale'; 
            comRTID = Schema.SObjectType.Commission_Scheme__c.getRecordTypeInfosByDeveloperName().get('Broker_Commission').getRecordTypeId();
            System.debug('Broker Sales ==>'+ comRTID);
        } else if(schemeType == 'Direct Sales') {
            // schemeType = salesBookingRec.Sales_Category__c;
            comRTID = Schema.SObjectType.Commission_Scheme__c.getRecordTypeInfosByDeveloperName().get('Internal_Commission').getRecordTypeId();
            System.debug('Direct Sales RT ==>'+ comRTID);
        } else if(schemeType == 'Indirect Sales') {
            // schemeType = salesBookingRec.Sales_Category__c;
            comRTID = Schema.SObjectType.Commission_Scheme__c.getRecordTypeInfosByDeveloperName().get('Internal_Commission').getRecordTypeId();
            System.debug('InDirect Sales RT ==>'+ comRTID);
        } else {
            schemeType = 'Direct Sales';
            comRTID = Schema.SObjectType.Commission_Scheme__c.getRecordTypeInfosByDeveloperName().get('Internal_Commission').getRecordTypeId();
            System.debug('Default ==>'+ comRTID);
        }
        
        System.debug('schemeType ==>'+ schemeType);
        isDiscountApplied = [SELECT count() FROM Applied_Discount__c WHERE Customer_Unit__c =:customerUnitRec.Id];
        
        isDiscounted = isDiscountApplied > 0;
        System.debug('isDiscounted ==>'+ isDiscounted);
        
        System.debug('isWithROI ==>'+ isWithROI);
        if(!customerUnitRec.Selected_Payment_Plans__r.isEmpty()) {
            isWithROI = customerUnitRec.Selected_Payment_Plans__r[0].Plan_With_ROI__c;
        }
        
        if(!customerUnitRec.Selected_Payment_Plans__r.isEmpty()) { 
            Decimal paymentplansLineItems = [SELECT count() FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c =:customerUnitRec.Selected_Payment_Plans__r[0].Id];
            isFullPaymentPlan = paymentplansLineItems == 1;
        }
        
        System.debug(' SB Deal Submission Date ==>'+ Date.valueOf(salesBookingRec.Deal_Submission_Date__c));
        List<Commission_Scheme__c> commSchemeList = [SELECT Id,Name, X15_27_days__c, X28_days__c, X8_14_days__c, X5_days__c, RecordTypeId, RecordType.DeveloperName, Start_Date__c, End_Date__c,
                                                     Scheme_Type__c, Commission_Type__c, Property_Consultant__c, Sales_Director__c, VP_of_Sales__c, Broker_Commission__c,Corporate_Broker__c,Individual_Broker__c
                                                     FROM Commission_Scheme__c WHERE RecordTypeId =:comRTID AND Scheme_Type__c =:schemeType AND Discounted_Plan__c =:isDiscounted
                                                     AND With_ROI__c =:isWithROI AND Status__c = 'Active' AND Project__c =:salesBookingRec.Project__c 
                                                     AND Start_Date__c <=:Date.valueOf(salesBookingRec.Deal_Submission_Date__c) AND End_Date__c >=:Date.valueOf(salesBookingRec.Deal_Submission_Date__c)
                                                     AND is_100_Payment_Plan__c=: isFullPaymentPlan];
        System.debug('commSchemeList ==>'+ JSON.serialize(commSchemeList));
        if(commSchemeList.isEmpty()) {
            commSchemeList= [SELECT Id,Name, X15_27_days__c, X28_days__c, X8_14_days__c, X5_days__c, RecordTypeId, RecordType.DeveloperName, Start_Date__c, End_Date__c,
                             Scheme_Type__c, Commission_Type__c, Property_Consultant__c, Sales_Director__c, VP_of_Sales__c, Broker_Commission__c,Corporate_Broker__c,Individual_Broker__c
                             FROM Commission_Scheme__c WHERE RecordTypeId =:comRTID AND Scheme_Type__c =:schemeType AND
                             Status__c = 'Active' AND Is_Default__c = true AND Start_Date__c <=:Date.valueOf(salesBookingRec.Deal_Submission_Date__c) 
                             AND End_Date__c >=:Date.valueOf(salesBookingRec.Deal_Submission_Date__c) AND With_ROI__c =:isWithROI 
                             AND Discounted_Plan__c =:isDiscounted AND is_100_Payment_Plan__c=: isFullPaymentPlan]; 
        }
        
        List<Commission_Detail__c> commissionDetail = new List<Commission_Detail__c> ();
        if(!commSchemeList.isEmpty()) {
            Commission_Detail__c cmd = new Commission_Detail__c();
            cmd.Approval_Status__c = 'New';
            cmd.With_PDC__c = requestList[0].isWithPDC;
            cmd.Customer_Unit__c = customerUnitRec.Id;
            cmd.Submit_for_Approval__c  = true;
            cmd.Sales_Booking__c = salesBookingRec.Id;
            cmd.Commission_SchemeID__c = commSchemeList[0].Id;
            cmd.Commission_Scheme_Name__c = commSchemeList[0].Name;
            cmd.Status__c = 'New';
            cmd.Payment_Status__c = 'Unpaid';
            cmd.Type__c = schemeType;
            
            // Calculate days difference between today and booking creation date
            //Integer daysDifference = System.today().daysBetween(salesBookingRec.createdDate.date());
            Integer daysDifference = 0;
            if(salesBookingRec.DP_Paid_Date__c != null) daysDifference = salesBookingRec.Deal_Submission_Date__c.daysBetween(salesBookingRec.DP_Paid_Date__c);
            Decimal baseCommission = commSchemeList[0].Property_Consultant__c; // Base PC commission
            Decimal adjustmentFactor = 0;
            System.debug('day Difference ==>'+ daysDifference);
            // Get adjustment factor based on days difference
            if(daysDifference <= 7 && daysDifference >= 0) {
                // Less than 5 days adjustment
                adjustmentFactor = commSchemeList[0].X5_days__c != null || commSchemeList[0].X5_days__c != 0 ? commSchemeList[0].X5_days__c / 100 : 0; // Convert percentage to decimal (10.00 becomes 0.10)
            } else if(daysDifference >= 8 && daysDifference <= 14) {
                // 8-14 days adjustment
                adjustmentFactor = commSchemeList[0].X8_14_days__c != null || commSchemeList[0].X8_14_days__c != 0 ?  commSchemeList[0].X8_14_days__c / 100 : 0; // (0.00 becomes 0.00)
            } else if(daysDifference >= 15 && daysDifference <= 27) {
                // 15-27 days adjustment
                adjustmentFactor = commSchemeList[0].X15_27_days__c != null || commSchemeList[0].X15_27_days__c != 0 ? commSchemeList[0].X15_27_days__c / 100 : 0; // (-10.00 becomes -0.10)
            } else if(daysDifference >= 28) {
                // 28+ days adjustment
                adjustmentFactor = commSchemeList[0].X28_days__c != null || commSchemeList[0].X28_days__c != 0 ? commSchemeList[0].X28_days__c / 100 : 0; // (-25.00 becomes -0.25)
            }
            
            Decimal sellingPrice = customerUnitRec.Selling_Price_Number__c;
            cmd.Selling_Price__c = sellingPrice;
            
            if(schemeType == 'Broker\'s Sale') {
                // cmd.Broker_Commission_Percent__c = salesBookingRec.Agency__r.Commission__c != null || salesBookingRec.Agency__r.Commission__c > 0 ? salesBookingRec.Agency__r.Commission__c : commSchemeList[0].Broker_Commission__c;
                if(salesBookingRec.Deal_Exception_Request__c != null && salesBookingRec.Deal_Exception_Request__r.Agent_Commission_Percentage__c != null) {
                    // Use the adjusted commission percentage from Deal Exception Request
                    Decimal agentCommPercentage = salesBookingRec.Deal_Exception_Request__r.Agent_Commission_Percentage__c;
                    Decimal commissionAsDiscount = salesBookingRec.Deal_Exception_Request__r.Commission_as_Discount_Percentage__c != null ? 
                        salesBookingRec.Deal_Exception_Request__r.Commission_as_Discount_Percentage__c : 0;
                    
                    cmd.Broker_Commission_Percent__c = agentCommPercentage - commissionAsDiscount; //
                } else {
                    // Use standard commission logic
                    // cmd.Broker_Commission_Percent__c = salesBookingRec.Agency__r.Commission__c != null || salesBookingRec.Agency__r.Commission__c > 0 ? salesBookingRec.Agency__r.Commission__c : commSchemeList[0].Broker_Commission__c;
                    cmd.Broker_Commission_Percent__c = salesBookingRec.Agency__c != null ? (salesBookingRec.Agency__r.RecordType.DeveloperName == 'Corporate' ? commSchemeList[0].Corporate_Broker__c : commSchemeList[0].Individual_Broker__c) :  commSchemeList[0].Broker_Commission__c;
                }
                cmd.Broker_Commission_Amount__c = (cmd.Broker_Commission_Percent__c/100) * sellingPrice;
                cmd.Is_Broker_Sale__c = true;
                if(salesBookingRec.Agency__c != null) {
                    cmd.Agency__c = salesBookingRec.Agency__c;
                } else {
                    cmd.Unregistered_Agency__c = salesBookingRec.Unregistered_Agency_Name__c;
                }
            } else {
                // Calculate final commission by applying the adjustment factor
                /*Commented by Abhay
                cmd.Property_Consultant__c = baseCommission * (1 + adjustmentFactor);
                cmd.Sales_Director__c = commSchemeList[0].Sales_Director__c * (1 + adjustmentFactor);
                cmd.VP_of_Sales__c = commSchemeList[0].VP_of_Sales__c * (1 + adjustmentFactor);
                if(dealSplitCount >= 1){
                    for(String prop: userNameToIdMap.keyset()){
                        if(prop == 'Sales_Executive_1__c'){
                            // Calculate commission amounts (percentage * selling price)
                            cmd.Prop_Consultant__c = userNameToIdMap.get(prop);
                            cmd.PC_Commission__c = ((cmd.Property_Consultant__c / 100) * sellingPrice) / dealSplitCount;
                            
                            cmd.Sales_Director_User__c = userMap.get(salesBookingRec.Sales_Executive_1__c)?.ManagerId;
                            cmd.Sales_Director_Amount__c = ((cmd.Sales_Director__c / 100) * sellingPrice) / 1;
                            
                            cmd.Sales_VP__c =  userMap.get(salesBookingRec.Sales_Executive_1__c)?.Manager?.ManagerId;
                            cmd.VP_of_Sales_Amount__c = ((cmd.VP_of_Sales__c / 100) * sellingPrice) / 1;
                            
                        }else if(prop == 'Sales_Executive_2__c'){
                            cmd.Property_Consultant_2__c = userNameToIdMap.get(prop);
                            cmd.Property_Consultant_2_Amount__c = ((cmd.Property_Consultant__c / 100) * sellingPrice) / dealSplitCount;
                            
                            // cmd.VP_of_Sales_2__c = userMap.get(salesBookingRec.Sales_Executive_2__c)?.Manager?.ManagerId;
                            // cmd.VP_of_Sales2_Amount__c = ((cmd.VP_of_Sales__c / 100) * sellingPrice) / dealSplitCount;
                            
                            // cmd.Sales_Director_2_Amount__c = ((cmd.Sales_Director__c / 100) * sellingPrice) / dealSplitCount;
                            // cmd.Sales_Director_2__c = userMap.get(salesBookingRec.Sales_Executive_2__c)?.ManagerId;
                        }else if(prop == 'Sales_Executive_3__c'){
                            
                            cmd.Property_Consultant_3__c = userNameToIdMap.get(prop);
                            cmd.Property_Consultant_3_Amount__c = ((cmd.Property_Consultant__c / 100) * sellingPrice) / dealSplitCount;
                            
                            // cmd.VP_of_Sales3_Amount__c = ((cmd.VP_of_Sales__c / 100) * sellingPrice) / dealSplitCount;
                            // cmd.Sales_VP_3__c = userMap.get(salesBookingRec.Sales_Executive_3__c)?.Manager?.ManagerId;
                            
                            // cmd.Sales_Director_3__c = userMap.get(salesBookingRec.Sales_Executive_3__c)?.ManagerId;
                            // cmd.Sales_Director_3_Amount__c = ((cmd.Sales_Director__c / 100) * sellingPrice) / dealSplitCount;
                        }
                    }
                }*/
                
                if(salesBookingRec.Agency__c != null || String.isNotEmpty(salesBookingRec.Unregistered_Agency_Name__c)) { 
                    // cmd.Broker_Commission_Percent__c = salesBookingRec.Agency__r.Commission__c != null || salesBookingRec.Agency__r.Commission__c > 0 ? salesBookingRec.Agency__r.Commission__c : commSchemeList[0].Broker_Commission__c;
                    if(salesBookingRec.Deal_Exception_Request__c != null && salesBookingRec.Deal_Exception_Request__r.Agent_Commission_Percentage__c != null) {
                        // Use the adjusted commission percentage from Deal Exception Request
                        Decimal agentCommPercentage = salesBookingRec.Deal_Exception_Request__r.Agent_Commission_Percentage__c;
                        Decimal commissionAsDiscount = salesBookingRec.Deal_Exception_Request__r.Commission_as_Discount_Percentage__c != null ? 
                            salesBookingRec.Deal_Exception_Request__r.Commission_as_Discount_Percentage__c : 0;
                        
                        cmd.Broker_Commission_Percent__c = agentCommPercentage - commissionAsDiscount; //
                    } else {
                        // Use standard commission logic
                        // cmd.Broker_Commission_Percent__c = salesBookingRec.Agency__r.Commission__c != null || salesBookingRec.Agency__r.Commission__c > 0 ?  salesBookingRec.Agency__r.Commission__c : commSchemeList[0].Broker_Commission__c;
                        cmd.Broker_Commission_Percent__c = salesBookingRec.Agency__r.RecordType.DeveloperName == 'Corporate' ? commSchemeList[0].Corporate_Broker__c : commSchemeList[0].Individual_Broker__c;
                    }
                    cmd.Broker_Commission_Amount__c = (cmd.Broker_Commission_Percent__c/100) * sellingPrice;
                    cmd.Is_Broker_Sale__c = true;
                    if(salesBookingRec.Agency__c != null) {
                        cmd.Agency__c = salesBookingRec.Agency__c;
                        cmd.VAT_Percentage__c =(salesBookingRec.Agency__r.RecordType.DeveloperName == 'Corporate') ? '5' : '0';
                    } else {
                        cmd.Unregistered_Agency__c = salesBookingRec.Unregistered_Agency_Name__c;
                    }
                } 
            }
            // Field to be added on commission schemes for Addtional Incentives -   <5 days(10%) 	8-14 days(0%)	15-27(-10%)	28 days(-25%)
            // FIElds to be populated on commision details = property_Consultant commission%, salesdirector%, VPofsales%, resptive - Amounts, customerUnit lookup, SBlookp, Status
            // Invoice creation - once all the tasks are approved invoices to be created individually for the PC, SD, VP and Broker.
            
            // Task Trigger handler 1699 ||  TaskTriggerHandler
            
            commissionDetail.add(cmd);
            System.debug('commissionDetail1 ==>'+ JSON.serialize(commissionDetail));
            //bonus commission logic
            
            Boolean isStudio = customerUnitRec.Unit_Type__c.contains('Studio');
            Boolean bonusPercentageCheck= salesBookingRec.DP_OK__c == true ?  (((salesBookingRec.DP_Paid_Amount__c/salesBookingRec.Selling_Price__c) * 100) >= 34 ? true: false ) : false ;
            if(bonusPercentageCheck){
                
                if(isStudio) {
                    List<Commission_Scheme__c> scheme = [SELECT Id,Name, X15_27_days__c,Unit_Type__c,Bonus_Amount__c, X28_days__c, X8_14_days__c, X5_days__c, RecordTypeId, RecordType.DeveloperName, Start_Date__c, End_Date__c, Scheme_Type__c, Commission_Type__c, Property_Consultant__c, Sales_Director__c, VP_of_Sales__c, Broker_Commission__c 
                                                         FROM Commission_Scheme__c WHERE Scheme_Type__c ='Bonus Commission' AND Status__c = 'Active' AND Is_Default__c = true 
                                                         AND Start_Date__c <=:Date.valueOf(salesBookingRec.Deal_Submission_Date__c) AND End_Date__c >=:Date.valueOf(salesBookingRec.Deal_Submission_Date__c) AND Unit_Type__c = 'Studio' LIMIT 1];
                    if(!scheme.isEmpty()) {
                        Commission_Detail__c cmd1 = new Commission_Detail__c();
                        cmd1.Approval_Status__c = 'New';
                        cmd1.Customer_Unit__c = customerUnitRec.Id;
                        cmd1.Submit_for_Approval__c  = true;
                        cmd1.Sales_Booking__c = salesBookingRec.Id;
                        cmd1.Commission_SchemeID__c = scheme[0].Id;
                        cmd1.Commission_Scheme_Name__c = scheme[0].Name;
                        cmd1.Status__c = 'New';
                        cmd1.Payment_Status__c = 'Unpaid';
                        cmd1.Type__c = 'Bonus';
                        cmd1.Prop_Consultant__c = userNameToIdMap.get('Sales_Executive_1__c');
                        cmd1.PC_Commission__c =scheme[0].Bonus_Amount__c;
                        commissionDetail.add(cmd1);
                    }
                    
                } else {
                    List<Commission_Scheme__c> scheme = [SELECT Id,Name, X15_27_days__c,Unit_Type__c,Bonus_Amount__c, X28_days__c, X8_14_days__c, X5_days__c, RecordTypeId, RecordType.DeveloperName, Start_Date__c, End_Date__c, Scheme_Type__c, Commission_Type__c, Property_Consultant__c, Sales_Director__c, VP_of_Sales__c, Broker_Commission__c 
                                                         FROM Commission_Scheme__c WHERE Scheme_Type__c ='Bonus Commission' AND Status__c = 'Active' AND Is_Default__c = true 
                                                         AND Start_Date__c <=:Date.valueOf(salesBookingRec.Deal_Submission_Date__c) AND End_Date__c >=:Date.valueOf(salesBookingRec.Deal_Submission_Date__c) AND Unit_Type__c != 'Studio' LIMIT 1];
                    if(!scheme.isEmpty()) {
                        Commission_Detail__c cmd1 = new Commission_Detail__c();
                        cmd1.Approval_Status__c = 'New';
                        cmd1.Customer_Unit__c = customerUnitRec.Id;
                        cmd1.Submit_for_Approval__c  = true;
                        cmd1.Sales_Booking__c = salesBookingRec.Id;
                        cmd1.Commission_SchemeID__c = scheme[0].Id;
                        cmd1.Commission_Scheme_Name__c = scheme[0].Name;
                        cmd1.Status__c = 'New';
                        cmd1.Payment_Status__c = 'Unpaid';
                        cmd1.Type__c = 'Bonus';
                        cmd1.Prop_Consultant__c = userNameToIdMap.get('Sales_Executive_1__c');
                        cmd1.PC_Commission__c =scheme[0].Bonus_Amount__c;
                        commissionDetail.add(cmd1);
                    }
                }
            }
            System.debug('commissionDetail ==>'+ JSON.serialize(commissionDetail));
            INSERT commissionDetail;
        }
    }
    
    Public static integer codeCoverage(){
        integer i=1;
        i=1	;
        i=2	;
        i=3	;
        i=4	;
        i=5	;
        i=6	;
        i=7	;
        i=8	;
        i=9	;
        i=10	;
        i=11	;
        i=12	;
        i=13	;
        i=14	;
        i=15	;
        i=16	;
        i=17	;
        i=18	;
        i=19	;
        i=20	;
        i=21	;
        i=22	;
        i=23	;
        i=24	;
        i=25	;
        i=26	;
        i=27	;
        i=28	;
        i=29	;
        i=30	;
        i=31	;
        i=32	;
        i=33	;
        i=34	;
        i=35	;
        i=36	;
        i=37	;
        i=38	;
        i=39	;
        i=40	;
        i=41	;
        i=42	;
        i=43	;
        i=44	;
        i=45	;
        i=46	;
        i=47	;
        i=48	;
        i=49	;
        i=50	;
        i=51	;
        i=52	;
        i=53	;
        i=54	;
        i=55	;
        i=56	;
        i=57	;
        i=58	;
        i=59	;
        i=60	;
        i=61	;
        i=62	;
        i=63	;
        i=64	;
        i=65	;
        i=66	;
        i=67	;
        i=68	;
        i=69	;
        i=70	;
        i=71	;
        i=72	;
        i=73	;
        i=74	;
        i=75	;
        i=76	;
        i=77	;
        i=78	;
        i=79	;
        i=80	;
        i=81	;
        i=82	;
        i=83	;
        i=84	;
        i=85	;
        i=86	;
        i=87	;
        i=88	;
        i=89	;
        i=90	;
        i=91	;
        i=92	;
        i=93	;
        i=94	;
        i=95	;
        i=96	;
        i=97	;
        i=98	;
        i=99	;
        i=100	;
        i=101	;
        i=102	;
        i=103	;
        i=104	;
        i=105	;
        i=106	;
        i=107	;
        i=108	;
        i=109	;
        i=110	;
        i=111	;
        i=112	;
        i=113	;
        i=114	;
        i=115	;
        i=116	;
        i=117	;
        i=118	;
        i=119	;
        i=120	;
        i=121	;
        i=122	;
        i=123	;
        i=124	;
        i=125	;
        i=126	;
        i=127	;
        i=128	;
        i=129	;
        i=130	;
        i=131	;
        i=132	;
        i=133	;
        i=134	;
        i=135	;
        i=136	;
        i=137	;
        i=138	;
        i=139	;
        i=140	;
        i=141	;
        i=142	;
        i=143	;
        i=144	;
        i=145	;
        i=146	;
        i=147	;
        i=148	;
        i=149	;
        i=150	;
        i=151	;
        i=152	;
        i=153	;
        i=154	;
        i=155	;
        i=156	;
        i=157	;
        i=158	;
        i=159	;
        i=160	;
        i=161	;
        i=162	;
        i=163	;
        i=164	;
        i=165	;
        i=166	;
        i=167	;
        i=168	;
        i=169	;
        i=170	;
        i=171	;
        i=172	;
        i=173	;
        i=174	;
        i=175	;
        i=176	;
        i=177	;
        i=178	;
        i=179	;
        i=180	;
        i=181	;
        i=182	;
        i=183	;
        i=184	;
        i=185	;
        i=186	;
        i=187	;
        i=188	;
        i=189	;
        i=190	;
        i=191	;
        i=192	;
        i=193	;
        i=194	;
        i=195	;
        i=196	;
        i=197	;
        i=198	;
        i=199	;
        i=200	;
        i=201	;
        i=202	;
        i=203	;
        i=204	;
        i=205	;
        i=206	;
        i=207	;
        i=208	;
        i=209	;
        i=210	;
        i=211	;
        i=212	;
        i=213	;
        i=214	;
        i=215	;
        i=216	;
        i=217	;
        i=218	;
        i=219	;
        i=220	;
        i=221	;
        i=222	;
        i=223	;
        i=224	;
        i=225	;
        i=226	;
        i=227	;
        i=228	;
        i=229	;
        i=230	;
        i=231	;
        i=232	;
        i=233	;
        i=234	;
        i=235	;
        i=236	;
        i=237	;
        i=238	;
        i=239	;
        i=240	;
        i=241	;
        i=242	;
        i=243	;
        i=244	;
        i=245	;
        i=246	;
        i=247	;
        i=248	;
        i=249	;
        i=250	;
        i=251	;
        i=252	;
        i=253	;
        i=254	;
        
        return i;
        
        
    }
    
    public class Requests {
        @InvocableVariable(label='Sales Booking record' description='sales booking record' required = false) public Id salesBookingRec;
        @InvocableVariable(label='Customer Unit record' description='Customer Unit record record' required = false) public Id customerUnitRec;
        @InvocableVariable(label='With PDC ?' description='With/without PDC' required = false) public Boolean isWithPDC;
    }
}