import { createServer } from 'http';
import { setupWebSocket } from './app/lib/websocket.server.ts';

const PORT = process.env.WEBSOCKET_PORT || 3001;

const httpServer = createServer();

// Setup WebSocket server
setupWebSocket(httpServer);

httpServer.listen(PORT, () => {
  console.log(`WebSocket server listening on port ${PORT}`);
});
