scrCoopDisconnect("");
if (tx_buf >= 0 && buffer_exists(tx_buf))
{
    buffer_delete(tx_buf);
    tx_buf = -1;
}
