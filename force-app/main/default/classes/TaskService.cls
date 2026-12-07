/*
Class Name: TaskService
Class Description: service class for task
Author: Karishma
Created Date: 08/12/2023
*/
public without sharing class TaskService {
    
    public static Id getGroupId(String type, String name){
        return [SELECT id,name,developerName FROM group 
                WHERE type =: type AND Name =: name].Id;
    }

    public static Map<Id,Sales_Booking__c> retriveBookingDetails(Set<Id> salesBookingIdSet){
        return new Map<Id,Sales_Booking__c>([SELECT ID, Name, OwnerId, SPA_Status__c, Delivery_Status__c,
                                            Dispatch_Date__c, Courier_Name__c, Deal_Status__c, AWB__c, 
                                            Sales_Executive_1__c, SPA_Collected_By__c, SPA_Generated__c
                                            FROM Sales_Booking__c 
                                                WHERE ID IN: salesBookingIdSet]);
    }
}