import { LightningElement, api, track } from 'lwc';
import getAvailability from '@salesforce/apex/AssignmentResourceController.getAvailability';
import updateAvailability from '@salesforce/apex/AssignmentResourceController.updateAvailability';
import USER_ID from '@salesforce/user/Id';

export default class Loginlogoutbutton extends LightningElement{
    @track isAvailable = false;
    userId = USER_ID; // Use the logged-in user's ID

    connectedCallback() {
        this.fetchAvailabilityStatus();
    }

    // Fetch initial availability status from Apex
    fetchAvailabilityStatus() {
        getAvailability({ userId: this.userId })
            .then((status) => {
                this.isAvailable = status === 'Available';
            })
            .catch((error) => {
                console.error('Error fetching availability:', error);
            });
    }

    // Handle Login (set to Available)
    handleAvailable() {
        this.updateAvailabilityStatus('Available');
    }

    // Handle Logout (set to Not Available)
    handleNotAvailable() {
        this.updateAvailabilityStatus('Not Available');
    }

    // Update the availability status on the server
    updateAvailabilityStatus(status) {
        updateAvailability({ userId: this.userId, availability: status })
            .then(() => {
                this.isAvailable = status === 'Available';
            })
            .catch((error) => {
                console.error('Error updating availability:', error);
            });
    }
}