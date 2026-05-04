const mongoose = require('mongoose');

const orderHistorySchema = new mongoose.Schema({
  orderId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Order',
    required: true,
    index: true,
  },
  customerId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true,
    index: true,
  },
  driverId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Driver',
    required: true,
  },
  statusAtClose: {
    type: String,
    enum: ['delivered'],
    default: 'delivered',
  },
  etaGiven: {
    type: Number, // minutes
    default: null,
  },
  actualDeliveryTime: {
    type: Date,
    default: null,
  },
  receiverName: {
    type: String,
    required: true,
  },
  pickupAddress: {
    formattedAddress: String,
    lat: Number,
    lng: Number,
  },
  dropoffAddress: {
    formattedAddress: String,
    lat: Number,
    lng: Number,
  },
  itemDescription: String,
  completedAt: {
    type: Date,
    default: Date.now,
  },
});

module.exports = mongoose.model('OrderHistory', orderHistorySchema);
