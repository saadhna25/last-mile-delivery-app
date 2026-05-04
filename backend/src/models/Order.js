const mongoose = require('mongoose');

const addressSchema = new mongoose.Schema({
  street: { type: String, required: true },
  city: { type: String, required: true },
  state: { type: String, required: true },
  postalCode: { type: String, required: true },
  lat: { type: Number, required: true },
  lng: { type: Number, required: true },
  formattedAddress: { type: String },
}, { _id: false });

const orderSchema = new mongoose.Schema({
  customerId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true,
    index: true,
  },
  driverId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Driver',
    default: null,
    index: true,
  },
  status: {
    type: String,
    enum: ['pending', 'assigned', 'pickedUp', 'inTransit', 'delivered'],
    default: 'pending',
    index: true,
  },
  pickupAddress: {
    type: addressSchema,
    required: true,
  },
  dropoffAddress: {
    type: addressSchema,
    required: true,
  },
  itemDescription: {
    type: String,
    required: [true, 'Item description is required'],
    maxlength: [500, 'Description cannot exceed 500 characters'],
  },
  receiverName: {
    type: String,
    required: [true, 'Receiver name is required'],
    trim: true,
  },
  receiverContact: {
    type: String,
    required: [true, 'Receiver contact is required'],
    match: [/^\+?[1-9]\d{9,14}$/, 'Please provide a valid contact number'],
  },
  etaMinutes: {
    type: Number,
    default: null,
  },
  etaCalculatedAt: {
    type: Date,
    default: null,
  },
  deliveredAt: {
    type: Date,
    default: null,
  },
  statusHistory: [{
    status: String,
    timestamp: { type: Date, default: Date.now },
    note: String,
  }],
  createdAt: {
    type: Date,
    default: Date.now,
  },
  updatedAt: {
    type: Date,
    default: Date.now,
  },
});

// Status transition validation
const VALID_TRANSITIONS = {
  pending: ['assigned'],
  assigned: ['pickedUp'],
  pickedUp: ['inTransit'],
  inTransit: ['delivered'],
  delivered: [],
};

orderSchema.methods.canTransitionTo = function (newStatus) {
  return VALID_TRANSITIONS[this.status]?.includes(newStatus) ?? false;
};

orderSchema.methods.transitionTo = function (newStatus, note = '') {
  if (!this.canTransitionTo(newStatus)) {
    throw new Error(`Invalid status transition: ${this.status} → ${newStatus}`);
  }
  this.status = newStatus;
  this.statusHistory.push({ status: newStatus, note });
  this.updatedAt = new Date();

  if (newStatus === 'delivered') {
    this.deliveredAt = new Date();
  }
  return this;
};

// Is calling allowed? Only during pickedUp and inTransit
orderSchema.virtual('isCallingAllowed').get(function () {
  return ['pickedUp', 'inTransit'].includes(this.status);
});

orderSchema.set('toJSON', { virtuals: true });
orderSchema.set('toObject', { virtuals: true });

module.exports = mongoose.model('Order', orderSchema);
