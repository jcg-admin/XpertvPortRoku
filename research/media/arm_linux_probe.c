/* Prueba mínima de C en Linux genérico; no representa el ABI de Roku. */
int probe(void)
{
    volatile unsigned int samples[4] = {19, 23, 41, 17};
    unsigned int sum = 0;
    for (unsigned int i = 0; i < 4; ++i)
        sum += samples[i];
    return sum == 100 ? 0 : 1;
}
