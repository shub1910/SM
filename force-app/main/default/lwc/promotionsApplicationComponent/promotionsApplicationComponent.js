// promotionsApplicationComponent.js
import { LightningElement, api, track } from 'lwc';
import getAllPromotionApplications from '@salesforce/apex/InventoryBookingController.getAllPromotionApplications';
import applyPromotion from '@salesforce/apex/InventoryBookingController.applyPromotion';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class PromotionsApplicationComponent extends LightningElement {
    @api inventoryId;
    @api projectId;
    @api buildingId;
    @api selectedInventoryData = [];
    inventoryIdTemp;
    selectedInventoryDataTemp = [];
    isLoading = false;
    @track promotionsList = [];
    noRecordsFound = false;
    @track showInvTable = true;
    
    promotionHeaders = ['Promotion', 'Type', 'Percentage(%) / Amount', 'Project / Inventory'];
    InventoryHeaders = ['Unit', 'Project', 'Unit Price', 'Other Charges', 'Regis Fees', 'Selling Price', 'Net Amount'];

    connectedCallback() {
        this.inventoryIdTemp = this.inventoryId;
        this.selectedInventoryDataTemp = JSON.parse(JSON.stringify(this.selectedInventoryData));
        console.log('this.selectedInventoryDataTemp'+this.selectedInventoryDataTemp);
        this.loadPromotions();
    }

    loadPromotions() {
        this.isLoading = true;
        this.promotionsList = [];
        
        if (this.selectedInventoryData?.[0]?.promotionList) {
            this.promotionsList = this.selectedInventoryData[0].promotionList.map(promo => ({
                ...promo,
                isAppliedPromotion: promo.isAppliedPromotion || false
            }));
            this.isLoading = false;
        } else {
            getAllPromotionApplications({
                projectId: this.projectId,
                buildingId: this.buildingId
            })
            .then(result => {
                this.promotionsList = result.map(promo => ({
                    ...promo,
                    isAppliedPromotion: false
                }));
                this.noRecordsFound = !this.promotionsList.length;
            })
            .catch(error => {
                console.error('Error loading promotions:', error);
                this.showToast('Error', 'Failed to load promotions', 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
        }
    }

    promotionApplyHandler(event) {
        try {
            const selectedPromotionId = event.currentTarget.dataset.id;
            const promotionName = event.currentTarget.dataset.name;
            
            this.isLoading = true;
            
            let updatedInventoryData = this.selectedInventoryData.map(inv => {
                const clonedInv = JSON.parse(JSON.stringify(inv));
                return this.applyPromotion(clonedInv, selectedPromotionId, promotionName);
            });

            this.selectedInventoryData = updatedInventoryData;
            // this.refreshDisplay();
        } catch (error) {
            console.error('Error applying promotion:', error);
            this.showToast('Error', 'Failed to apply promotion', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    promotionUnApplyHandler(event) {
        try {
            const selectedPromotionId = event.currentTarget.dataset.id;
            const promotionName = event.currentTarget.dataset.name;
            
            this.isLoading = true;
            
            let updatedInventoryData = this.selectedInventoryData.map(inv => {
                const clonedInv = JSON.parse(JSON.stringify(inv));
                return this.unapplyPromotion(clonedInv, selectedPromotionId, promotionName);
            });

            this.selectedInventoryData = updatedInventoryData;
            // this.refreshDisplay();
        } catch (error) {
            console.error('Error unapplying promotion:', error);
            this.showToast('Error', 'Failed to unapply promotion', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    applyPromotion(inventory, promotionId, promotionName) {
        const promotion = this.promotionsList.find(p => p.promotionId === promotionId);
        if (!promotion || !this.checkValidation(inventory, promotion, promotionName, promotionId)) {
            return inventory;
        }

        // Update promotion status
        this.promotionsList = this.promotionsList.map(p => {
            if (p.promotionId === promotionId) {
                return { ...p, isAppliedPromotion: true };
            }
            return p;
        });

        // Apply the promotion calculations
        if (promotion.promotion.includes('Registration Fees')) {
            return this.applyRegistrationFeesPromotion(inventory, promotion);
        } else {
            return this.applyOtherChargesPromotion(inventory, promotion);
        }
    }

    unapplyPromotion(inventory, promotionId, promotionName) {
        const promotion = this.promotionsList.find(p => p.promotionId === promotionId);
        if (!promotion) return inventory;

        // Update promotion status
        this.promotionsList = this.promotionsList.map(p => {
            if (p.promotionId === promotionId) {
                return { ...p, isAppliedPromotion: false };
            }
            return p;
        });

        // Reverse the promotion calculations
        if (promotion.promotion.includes('Registration Fees')) {
            return this.reverseRegistrationFeesPromotion(inventory, promotion);
        } else {
            return this.reverseOtherChargesPromotion(inventory, promotion);
        }
    }

    applyRegistrationFeesPromotion(inventory, promotion) {
        const updated = { ...inventory };
        if (promotion.promotionType === 'Percentage') {
            updated.regisFeesPercentage -= promotion.promotionDiscountPercentage;
            updated.regisFees = (updated.regisFeesPercentage / 100) * updated.sellingPrice;
        } else {
            updated.regisFees -= promotion.promotionDiscountAmount;
        }
        
        return this.recalculateAmounts(updated);
    }

    reverseRegistrationFeesPromotion(inventory, promotion) {
        const updated = { ...inventory };
        if (promotion.promotionType === 'Percentage') {
            updated.regisFeesPercentage += promotion.promotionDiscountPercentage;
            updated.regisFees = (updated.regisFeesPercentage / 100) * updated.sellingPrice;
        } else {
            updated.regisFees += promotion.promotionDiscountAmount;
        }
        
        return this.recalculateAmounts(updated);
    }

    applyOtherChargesPromotion(inventory, promotion) {
        const updated = { ...inventory };
        const updatedCharges = updated.listOfOtherCharges.map(charge => {
            if (charge.chargesName === promotion.promotion) {
                const updatedCharge = { ...charge };
                if (promotion.promotionType === 'Percentage') {
                    updatedCharge.chargesPercentageRate -= promotion.promotionDiscountPercentage;
                    updatedCharge.chargesAmount = this.calculateChargeAmount(updatedCharge, updated.sellingPrice);
                } else {
                    updatedCharge.chargesAmount -= promotion.promotionDiscountAmount;
                }
                return updatedCharge;
            }
            return charge;
        });

        updated.listOfOtherCharges = updatedCharges;
        return this.recalculateAmounts(updated);
    }

    reverseOtherChargesPromotion(inventory, promotion) {
        const updated = { ...inventory };
        const updatedCharges = updated.listOfOtherCharges.map(charge => {
            if (charge.chargesName === promotion.promotion) {
                const updatedCharge = { ...charge };
                if (promotion.promotionType === 'Percentage') {
                    updatedCharge.chargesPercentageRate += promotion.promotionDiscountPercentage;
                    updatedCharge.chargesAmount = this.calculateChargeAmount(updatedCharge, updated.sellingPrice);
                } else {
                    updatedCharge.chargesAmount += promotion.promotionDiscountAmount;
                }
                return updatedCharge;
            }
            return charge;
        });

        updated.listOfOtherCharges = updatedCharges;
        return this.recalculateAmounts(updated);
    }

    calculateChargeAmount(charge, sellingPrice) {
        let amount = (charge.chargesPercentageRate / 100) * sellingPrice;
        if (charge.chargesVatRate) {
            amount += (amount * charge.chargesVatRate) / 100;
        }
        return amount;
    }

    recalculateAmounts(inventory) {
        const updated = { ...inventory };
        
        // Calculate registration fees with VAT
        updated.regFeesWithVatRate = updated.regFeesVatRate && updated.regFeesVatRate !== 0
            ? updated.regisFees + (updated.regisFees * updated.regFeesVatRate) / 100
            : updated.regisFees;

        // Calculate total other charges
        updated.otherCharges = updated.listOfOtherCharges.reduce(
            (total, charge) => total + charge.chargesAmount, 0
        );

        // Calculate final net amount
        updated.netAmount = updated.sellingPrice + 
                          updated.otherCharges + 
                          updated.regFeesWithVatRate + 
                          updated.vatAmount;

        return updated;
    }

    refreshDisplay() {
        this.showInvTable = false;
        setTimeout(() => {
            this.showInvTable = true;
        }, 10);
    }

    // Your existing methods
    checkValidation(selectedInventory, promotion, promotionName, selectedPromotionId) {
        // Your existing validation logic
        return true; // Modified as needed
    }

    promotionProceedHandler() {
        this.dispatchEvent(new CustomEvent('proceedpromotion', {
            detail: {
                selectedInventoryData: this.selectedInventoryData,
                promotionData: this.promotionsList
            }
        }));
        this.closeModal();
    }

    closeModal() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    refreshHandler() {
        this.isLoading = true;
        this.inventoryId = this.inventoryIdTemp;
        this.selectedInventoryData = JSON.parse(JSON.stringify(this.selectedInventoryDataTemp));
        this.loadPromotions();
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant,
                mode: 'dismissible'
            })
        );
    }
}