import { LightningElement,api,wire } from 'lwc';
import getBuyerInfo from '@salesforce/apex/TaskUtility.getBuyerInfo';
export default class DocumentsDisclaimer extends LightningElement {
    buyerType; // Buyer Type passed from parent or screen flow
    subSection; // Subsection for buyer type (e.g., 'UAE Residence', 'International')
    @api recordId;

    kycData = {
        individual: {
            uaeResidence: [
                "Passport with Proof of Signature",
                "Emirates ID",
                "Residence Visa (old EID)",
                "Signed Sales Offer",
                "Group CEO Discount Approval ",
                "Broker Email for Agent Commission Reduction ",
                "Proof of Payment (POP)"
            ],
            international: [
                "Passport with Proof of Signature",
                "Self Attested Passport",
                "Signed Sales Offer",
                "Group CEO Discount Approval ",
                "Broker Email for Agent Commission Reduction ",
                "Proof of Payment (POP)"
            ]
        },
        corporate: {
            ded: [
                "Trade License",
                "Memorandum of Association (MOA)",
                "No Objection Certificate (NOC)",
                "Signed Sales Offer",
                "Group CEO Discount Approval ",
                "Broker Email for Agent Commission Reduction ",
                "Proof of Payment (POP)"
            ],
            dmccFreezone: [
                "Incorporation Certificate",
                "Memorandum of Association (MOA)",
                "No Objection Certificate (NOC)",
                "Incumbency Certificate",
                "Good Standing Certificate",
                "Signed Sales Offer",
                "Group CEO Discount Approval ",
                "Broker Email for Agent Commission Reduction ",
                "Proof of Payment (POP)"
            ]
        }
    };

     // Wire the Apex method to fetch buyer info
    @wire(getBuyerInfo, { recordId: '$recordId' })
    wiredBuyerInfo({ error, data }) {
        if (data) {
            this.buyerType = data.buyerType;
            this.subSection = data.subSection;
        } else if (error) {
            console.error('Error fetching buyer info: ', error);
        }
    }

    get disclaimerList() {
        /*
        // Check if it's Individual or Corporate and return correct documents
        if (this.buyerType === 'Individual') {
            if (this.subSection === 'United Arab Emirates') {
                return this.kycData.individual.uaeResidence;
            } else if (this.subSection === 'International') {
                return this.kycData.individual.international;
            } else{
                return this.kycData.individual.uaeResidence;
            }
        } else if (this.buyerType === 'Corporate') {
            if (this.subSection === 'Registered in DED') {
                return this.kycData.corporate.ded;
            } else if (this.subSection === 'DMCC/RAK/Freezone Company') {
                return this.kycData.corporate.dmccFreezone;
            }else{
                return this.kycData.corporate.ded;
            }
        }
        return [];
        */
       return [
            "Upload the below KYC Checklist",
            "Passport with Proof of Signature",
            "Self Attested Passport",
            "Broker Email for Agent Commission Reduction",
            "Proof of Payment (POP)"
        ];

    }

    // get headerTitle() {
    //     if (this.buyerType === 'Individual') {
    //         return "Individual / Customer - " + this.subSection;
    //     } else if (this.buyerType === 'Corporate') {
    //         return "Company / Corporate - " + this.subSection;
    //     }
    //     return "KYC Checklist";
    // }
    // kycData = {
    //     individual: {
    //         uaeResidence: [
    //             "Passport with Proof of Signature",
    //             "Emirates ID",
    //             "Residence Visa (old EID)",
    //             "Signed Sales Offer",
    //             "Group CEO Discount Approval (if applicable)",
    //             "Broker Email for Agent Commission Reduction (if applicable)",
    //             "Proof of Payment (POP)"
    //         ],
    //         international: [
    //             "Passport with Proof of Signature",
    //             "Self Attested Passport",
    //             "Signed Sales Offer",
    //             "Group CEO Discount Approval (if applicable)",
    //             "Broker Email for Agent Commission Reduction (if applicable)",
    //             "Proof of Payment (POP)"
    //         ]
    //     },
    //     corporate: {
    //         ded: [
    //             "Trade License",
    //             "Memorandum of Association (MOA)",
    //             "No Objection Certificate (NOC)",
    //             "Signed Sales Offer",
    //             "Group CEO Discount Approval (if applicable)",
    //             "Broker Email for Agent Commission Reduction (if applicable)",
    //             "Proof of Payment (POP)"
    //         ],
    //         dmccFreezone: [
    //             "Incorporation Certificate",
    //             "Memorandum of Association (MOA)",
    //             "No Objection Certificate (NOC)",
    //             "Incumbency Certificate",
    //             "Good Standing Certificate",
    //             "Signed Sales Offer",
    //             "Group CEO Discount Approval (if applicable)",
    //             "Broker Email for Agent Commission Reduction (if applicable)",
    //             "Proof of Payment (POP)"
    //         ]
    //     }
    // };
    
}